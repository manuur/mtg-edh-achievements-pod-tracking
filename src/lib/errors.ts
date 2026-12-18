import { ZodError } from "zod";

export type ErrorCode =
  | "UNAUTHENTICATED"
  | "FORBIDDEN"
  | "NOT_FOUND"
  | "CONFLICT"
  | "CLAIM_EMAIL_IN_USE"
  | "ACHIEVEMENT_IN_USE"
  | "VALIDATION_ERROR"
  | "DATABASE_UNAVAILABLE"
  | "RATE_LIMITED"
  | "INTERNAL_ERROR";

export class AppError extends Error {
  constructor(
    public readonly status: number,
    public readonly code: ErrorCode,
    message: string,
    public readonly fieldErrors?: Record<string, string[]>,
  ) {
    super(message);
    this.name = "AppError";
  }
}

export function toAppError(error: unknown): AppError {
  if (error instanceof AppError) return error;
  if (error instanceof ZodError) {
    return new AppError(422, "VALIDATION_ERROR", "The request could not be validated.", error.flatten().fieldErrors);
  }
  let databaseCandidate: unknown = error;
  for (let depth = 0; depth < 3; depth++) {
    if (!databaseCandidate || typeof databaseCandidate !== "object") break;
    if ("code" in databaseCandidate && typeof (databaseCandidate as { code?: unknown }).code === "string") break;
    databaseCandidate = "cause" in databaseCandidate ? (databaseCandidate as { cause?: unknown }).cause : undefined;
  }
  const databaseError = databaseCandidate && typeof databaseCandidate === "object" && "code" in databaseCandidate
    ? databaseCandidate as { code?: string; message?: string; constraint?: string }
    : undefined;
  if (databaseError?.code === "23505" && (databaseError.constraint === "player_claim_emails_email_normalized_unique"
    || databaseError.message?.includes("player_claim_emails_email_normalized_unique"))) {
    return new AppError(409, "CLAIM_EMAIL_IN_USE", "This Google email is already assigned to another player profile.");
  }
  if (error instanceof Error && /unique|duplicate/i.test(error.message)) {
    return new AppError(409, "CONFLICT", "A record with those values already exists.");
  }
  if (databaseError) {
    if (databaseError.code === "42501") return new AppError(403, "FORBIDDEN", "The database denied this action.");
    if (["23514", "22P02", "22023"].includes(databaseError.code ?? "")) {
      return new AppError(422, "VALIDATION_ERROR", databaseError.message ?? "The data is invalid.");
    }
    if (["23505", "40001"].includes(databaseError.code ?? "")) {
      return new AppError(409, "CONFLICT", databaseError.message ?? "The change conflicts with current data.");
    }
    if (databaseError.code === "23503" && databaseError.constraint === "achievement_in_use") {
      return new AppError(409, "ACHIEVEMENT_IN_USE", "Reassign this achievement from the active game mode before archiving or deleting it.");
    }
  }
  return new AppError(500, "INTERNAL_ERROR", "An unexpected error occurred.");
}
