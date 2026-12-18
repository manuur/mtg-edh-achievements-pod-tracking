import Link from "next/link";
import { Badge, Card, PageHeader } from "@/components/ui";
import { MemberActions, MemberForm } from "@/components/forms/member-form";
import { requireUserContext } from "@/lib/auth/server";
import { getPod, listMembers } from "@/server/pods";

export default async function PlayersPage({ params }: { params: Promise<{ podId: string }> }) {
  const { podId } = await params;
  const context = await requireUserContext();
  const [pod, members] = await Promise.all([getPod(context, podId), listMembers(context, podId)]);
  const canManagePlayers = pod.role === "ADMIN";
  const removedPlayers = members.filter((member) => member.status === "ARCHIVED");
  const groups = [
    { title: "POD members", players: members.filter((member) => member.status === "ACTIVE" && member.membershipType === "REGULAR") },
    { title: "Invited players", players: members.filter((member) => member.status === "ACTIVE" && member.membershipType === "INVITED") },
    ...(removedPlayers.length ? [{ title: "Removed players", players: removedPlayers }] : []),
  ];

  return <div className="grid gap-6">
    <PageHeader title="Players" description="Invited players can join games and have Guest access if they claim their profile. The leaderboard ranks POD members." />
    <div className={canManagePlayers ? "grid gap-6 xl:grid-cols-[minmax(0,1fr)_320px]" : "grid gap-6"}>
      <div className="grid min-w-0 gap-4">
        {groups.map(({ title, players }) => <Card key={title} className="overflow-hidden">
          <h2 className="border-b border-white/8 px-5 py-3 font-display text-xl">{title}</h2>
          {players.length ? <ul className="divide-y divide-white/7">
            {players.map((player) => <li key={player.playerId} className="grid gap-4 p-5 sm:grid-cols-[minmax(0,1fr)_minmax(0,1.35fr)] sm:items-start">
              <div className="min-w-0">
                <Link href={`/players/${player.playerId}?podId=${podId}`} className="break-words font-semibold hover:text-amber-200">{player.displayName}</Link>
                <div className="mt-2 flex flex-wrap items-center gap-2">
                  <Badge tone={player.role === "ADMIN" ? "amber" : player.role === "EDITOR" ? "violet" : "neutral"}>{player.role}</Badge>
                  <span className="text-xs text-stone-400">{player.claimed ? "Claimed" : "Unclaimed"}</span>
                  {player.status === "ARCHIVED" && player.membershipType === "INVITED" && <Badge>Invited</Badge>}
                </div>
              </div>
              {canManagePlayers && <MemberActions podId={podId} {...player} canLinkExistingAccount={context.isSuperuser} />}
            </li>)}
          </ul> : <p className="px-5 py-4 text-sm text-stone-500">No {title.toLowerCase()} yet.</p>}
        </Card>)}
      </div>
      {canManagePlayers && <Card className="h-fit p-5">
        <h2 className="font-display mb-1 text-xl">Add player</h2>
        <p className="mb-5 text-xs leading-5 text-stone-500">An exact Google email lets this profile be claimed later.</p>
        <MemberForm podId={podId} />
      </Card>}
    </div>
  </div>;
}
