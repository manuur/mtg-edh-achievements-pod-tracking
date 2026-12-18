"use client";

import { useState, type FormEvent } from "react";
import { ActionError, Button, Field, inputClass } from "@/components/ui";
import { useActionError } from "@/lib/action-error";
import { ApiClientError, apiRequest } from "@/lib/client-api";
import { useLoadingRouter } from "@/lib/loading-router";
import { POD_MEMBERSHIP_TYPES, POD_MEMBERSHIP_TYPE_LABELS, type PodMembershipType } from "@/lib/pod-membership";
import type { PodRole } from "@/lib/validation";

function PlayerTypeOptions() {
  return POD_MEMBERSHIP_TYPES.map((type) => <option key={type} value={type}>{POD_MEMBERSHIP_TYPE_LABELS[type]}</option>);
}

export function MemberForm({ podId }: { podId: string }) {
  const router = useLoadingRouter();
  const [pending, setPending] = useState(false);
  const [error, setError] = useState<string>();
  const [membershipType, setMembershipType] = useState<PodMembershipType>("REGULAR");

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = event.currentTarget;
    const data = new FormData(form);
    setPending(true);
    setError(undefined);
    try {
      await apiRequest(`/api/v1/pods/${podId}/members`, {
        method: "POST",
        body: JSON.stringify({
          displayName: data.get("displayName"),
          email: data.get("email"),
          role: data.get("role") ?? "GUEST",
          membershipType,
        }),
      });
      form.reset();
      setMembershipType("REGULAR");
      router.refresh();
    } catch (cause) {
      setError(cause instanceof ApiClientError ? cause.message : "Could not add the player.");
    } finally {
      setPending(false);
    }
  }

  return <form onSubmit={submit} className="grid gap-4">
    <Field label="Display name"><input name="displayName" required maxLength={80} className={inputClass} placeholder="Player name" /></Field>
    <Field label="Google email · optional"><input name="email" type="email" className={inputClass} placeholder="player@gmail.com" /></Field>
    <Field label="Player type">
      <select value={membershipType} onChange={(event) => setMembershipType(event.target.value as PodMembershipType)} className={inputClass}>
        <PlayerTypeOptions />
      </select>
    </Field>
    {membershipType === "REGULAR" && <Field label="Starting role">
      <select name="role" defaultValue="GUEST" className={inputClass}>
        <option value="GUEST">Guest</option>
        <option value="EDITOR">Editor (claimed accounts only)</option>
        <option value="ADMIN">Administrator (claimed accounts only)</option>
      </select>
    </Field>}
    <Button type="submit" disabled={pending}>{pending ? "Adding…" : "Add player"}</Button>
    <ActionError message={error} />
  </form>;
}

type MembershipChange = { role: PodRole } | { membershipType: PodMembershipType } | { status: "ACTIVE" | "ARCHIVED" } | { claimEmail: string; linkExistingAccount?: true };

export function MemberActions({ podId, playerId, role, membershipType, status, claimed, version, canLinkExistingAccount = false }: {
  podId: string;
  playerId: string;
  role: PodRole;
  membershipType: PodMembershipType;
  status: "ACTIVE" | "ARCHIVED";
  claimed: boolean;
  version: number;
  canLinkExistingAccount?: boolean;
}) {
  const router = useLoadingRouter();
  const [pending, setPending] = useState(false);
  const { clearError, showError, errorFor } = useActionError();
  const [claimEmail, setClaimEmail] = useState("");
  const [conflictingEmail, setConflictingEmail] = useState<string>();
  const archived = status === "ARCHIVED";

  async function update(action: string, change: MembershipChange) {
    const archive = "status" in change && change.status === "ARCHIVED";
    setPending(true);
    setConflictingEmail(undefined);
    clearError();
    try {
      await apiRequest(`/api/v1/pods/${podId}/members/${playerId}`, {
        method: archive ? "DELETE" : "PATCH",
        body: JSON.stringify(archive ? { version } : { ...change, version }),
      });
      if ("claimEmail" in change) setClaimEmail("");
      router.refresh();
    } catch (cause) {
      if ("claimEmail" in change && cause instanceof ApiClientError && cause.code === "CLAIM_EMAIL_IN_USE") {
        setConflictingEmail(change.claimEmail);
      }
      showError(action, cause instanceof ApiClientError ? cause.message : "Could not update the player.");
    } finally {
      setPending(false);
    }
  }

  return <div className="grid gap-2">
    {!archived && <div className="grid gap-2 sm:grid-cols-2">
      <div className="grid content-start gap-2">
        <Field label="Player type">
          <select disabled={pending} value={membershipType} onChange={(event) => void update("type", { membershipType: event.target.value as PodMembershipType })} className={inputClass}>
            <PlayerTypeOptions />
          </select>
        </Field>
        <ActionError message={errorFor("type")} />
      </div>
      {membershipType === "REGULAR" && <div className="grid content-start gap-2">
        <Field label="Role">
          <select disabled={pending} value={role} onChange={(event) => void update("role", { role: event.target.value as PodRole })} className={inputClass}>
            <option value="GUEST">Guest</option>
            <option value="EDITOR" disabled={!claimed}>Editor</option>
            <option value="ADMIN" disabled={!claimed}>Admin</option>
          </select>
        </Field>
        <ActionError message={errorFor("role")} />
      </div>}
    </div>}
    <div className="grid gap-2 justify-items-start">
      <button type="button" disabled={pending} onClick={() => void update("status", { status: archived ? "ACTIVE" : "ARCHIVED" })} className={archived ? "rounded-lg px-2 py-1.5 text-xs text-emerald-300 hover:bg-emerald-400/10" : "rounded-lg px-2 py-1.5 text-xs text-red-300 hover:bg-red-400/10"}>
        {archived ? "Restore" : "Remove"}
      </button>
      <ActionError message={errorFor("status")} />
    </div>
    {!claimed && <div className="grid gap-2">
      <div className="flex gap-1">
        <input aria-label="Google claim email" type="email" value={claimEmail} onChange={(event) => { setClaimEmail(event.target.value); setConflictingEmail(undefined); }} placeholder="Google email" className="h-8 min-w-0 flex-1 rounded-lg border border-white/10 bg-stone-900 px-2 text-xs" />
        <button type="button" disabled={pending || !claimEmail} onClick={() => void update("email", { claimEmail })} className="rounded-lg px-2 text-xs text-amber-200 hover:bg-amber-300/10">Set</button>
      </div>
      <ActionError message={errorFor("email")} />
      {canLinkExistingAccount && !archived && conflictingEmail === claimEmail && <div className="grid gap-2 rounded-lg border border-amber-300/20 p-3">
        <p className="text-xs leading-5 text-stone-400">Link the existing Google account to this player and archive its empty duplicate profile. The selected player keeps their game history, decks, and achievements.</p>
        <Button type="button" variant="secondary" disabled={pending} onClick={() => void update("email", { claimEmail, linkExistingAccount: true })}>Link existing account</Button>
      </div>}
    </div>}
  </div>;
}
