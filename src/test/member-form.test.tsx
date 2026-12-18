import { cleanup, render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, describe, expect, it, vi } from "vitest";
import { MemberActions } from "@/components/forms/member-form";

const { refresh } = vi.hoisted(() => ({ refresh: vi.fn() }));
vi.mock("@/lib/loading-router", () => ({ useLoadingRouter: () => ({ refresh }) }));

const member = {
  podId: "10000000-0000-4000-8000-000000000001",
  playerId: "10000000-0000-4000-8000-000000000002",
  membershipType: "REGULAR",
  role: "GUEST",
  status: "ACTIVE",
  claimed: false,
  version: 1,
} as const;
const email = "existing-login@example.test";

function conflictResponse() {
  return Response.json({ error: { code: "CLAIM_EMAIL_IN_USE", message: "This Google email is already assigned to another player profile." } }, { status: 409 });
}

afterEach(() => { cleanup(); vi.unstubAllGlobals(); refresh.mockReset(); });

describe("member claim email", () => {
  it("requires an explicit Superadmin action before linking a conflicting Google account", async () => {
    const fetch = vi.fn().mockResolvedValueOnce(conflictResponse()).mockResolvedValueOnce(Response.json({ data: member }));
    vi.stubGlobal("fetch", fetch);
    const user = userEvent.setup();
    render(<MemberActions {...member} canLinkExistingAccount />);

    await user.type(screen.getByRole("textbox", { name: "Google claim email" }), email);
    expect(screen.queryByRole("button", { name: "Link existing account" })).toBeNull();
    await user.click(screen.getByRole("button", { name: "Set" }));
    const link = await screen.findByRole("button", { name: "Link existing account" });
    expect(JSON.parse(fetch.mock.calls[0][1].body)).toEqual({ version: 1, claimEmail: email });

    await user.click(link);
    expect(JSON.parse(fetch.mock.calls[1][1].body)).toEqual({ version: 1, claimEmail: email, linkExistingAccount: true });
    await waitFor(() => expect(refresh).toHaveBeenCalledOnce());
  });

  it("shows the conflict without offering account linking to regular pod admins", async () => {
    vi.stubGlobal("fetch", vi.fn().mockResolvedValueOnce(conflictResponse()));
    const user = userEvent.setup();
    render(<MemberActions {...member} />);
    await user.type(screen.getByRole("textbox", { name: "Google claim email" }), email);
    await user.click(screen.getByRole("button", { name: "Set" }));
    expect(await screen.findByText(/already assigned to another player profile/)).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: "Link existing account" })).toBeNull();
  });
});
