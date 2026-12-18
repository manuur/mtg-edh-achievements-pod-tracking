import { eq, sql } from "drizzle-orm";
import { getDb } from "@/db/client";
import { playerClaimEmails, players } from "@/db/schema";
import { requireSuperuser } from "@/lib/authorization";
import type { UserContext } from "@/lib/auth/server";
import { AppError } from "@/lib/errors";

export async function linkExistingGoogleAccount(context: UserContext, podId: string, targetPlayerId: string, email: string) {
  requireSuperuser(context);
  const db = getDb(context);
  const claim = await db.query.playerClaimEmails.findFirst({ where: eq(playerClaimEmails.emailNormalized, email) });
  if (!claim?.claimedAt) {
    throw new AppError(409, "CONFLICT", "No claimed Google account is linked to this email.");
  }
  if (claim.playerId === targetPlayerId) {
    const target = await db.query.players.findFirst({ where: eq(players.id, targetPlayerId) });
    if (target?.authUserId && !target.archivedAt) return;
    throw new AppError(409, "CONFLICT", "The account link has changed. Refresh the player list and try again.");
  }

  const sourcePlayerId = claim.playerId;
  // Neon HTTP batches execute in one transaction. Lock both profiles before
  // reading their current claims and checking every gameplay reference.
  const [, , result] = await db.batch([
    db.execute(sql`
      select id from app.players
      where id in (${sourcePlayerId}::uuid, ${targetPlayerId}::uuid)
      order by id for update
    `),
    db.execute(sql`
      select player_id from private.player_claim_emails
      where player_id in (${sourcePlayerId}::uuid, ${targetPlayerId}::uuid)
      order by player_id for update
    `),
    db.execute<{ linked: boolean }>(sql`
      with eligible as materialized (
        select source.id as source_id, target.id as target_id, source.auth_user_id,
          actor.id as actor_id, source.theme_preference
        from app.players source
        join private.player_claim_emails source_claim on source_claim.player_id = source.id
        join neon_auth."user" auth_user on auth_user.id::text = source.auth_user_id
        join app.players target on target.id = ${targetPlayerId}::uuid
        join app.pod_memberships target_member on target_member.player_id = target.id
          and target_member.pod_id = ${podId}::uuid
        join app.players actor on actor.id = ${context.player.id}::uuid
          and actor.auth_user_id = ${context.user.id} and actor.archived_at is null
        join private.app_superuser superadmin on superadmin.auth_user_id = actor.auth_user_id
        join app.pod_memberships actor_member on actor_member.player_id = actor.id
          and actor_member.pod_id = target_member.pod_id
        join app.pods pod on pod.id = target_member.pod_id and pod.archived_at is null
        where source.id = ${sourcePlayerId}::uuid and source.id <> actor.id
          and source.archived_at is null and source_claim.claimed_at is not null
          and source_claim.email_normalized = ${email}
          and lower(btrim(auth_user.email)) = source_claim.email_normalized and auth_user."emailVerified"
          and exists (select 1 from neon_auth.account account where account."userId" = auth_user.id and account."providerId" = 'google')
          and target.auth_user_id is null and target.archived_at is null
          and target_member.status = 'ACTIVE' and target_member.archived_at is null
          and actor_member.role = 'ADMIN' and actor_member.status = 'ACTIVE' and actor_member.archived_at is null
          and not exists (select 1 from private.app_superuser where auth_user_id = source.auth_user_id)
          and not exists (select 1 from private.player_claim_emails where player_id = target.id and claimed_at is not null)
          and not exists (select 1 from app.pod_memberships where player_id = source.id)
          and not exists (select 1 from app.pods where created_by_player_id = source.id)
          and not exists (select 1 from app.decks where source.id in (owner_player_id, created_by_player_id))
          and not exists (select 1 from app.games where source.id in (winner_player_id, created_by_player_id, updated_by_player_id))
          and not exists (select 1 from app.game_participants where player_id = source.id)
          and not exists (select 1 from app.achievements where created_by_player_id = source.id)
          and not exists (select 1 from app.game_modes where created_by_player_id = source.id)
          and not exists (select 1 from app.achievement_automation_rules where created_by_player_id = source.id)
          and not exists (select 1 from app.pod_player_achievements where source.id in (player_id, granted_by_player_id, revoked_by_player_id))
          and not exists (select 1 from app.automatic_achievement_suppressions where source.id in (player_id, suppressed_by_player_id))
      ), cleared_pending_claim as (
        delete from private.player_claim_emails pending using eligible
        where pending.player_id = eligible.target_id and pending.claimed_at is null
        returning pending.player_id
      ), released as (
        update app.players source set auth_user_id = null, archived_at = now(), updated_at = now(), version = source.version + 1
        from eligible where source.id = eligible.source_id
        returning eligible.*
      ), attached as (
        update app.players target set auth_user_id = released.auth_user_id,
          theme_preference = released.theme_preference, updated_at = now(), version = target.version + 1
        from released where target.id = released.target_id
        returning target.id as target_id, released.source_id, released.actor_id
      ), moved_claim as (
        update private.player_claim_emails source_claim set player_id = attached.target_id
        from attached where source_claim.player_id = attached.source_id
          and (select count(*) from cleared_pending_claim) <= 1
        returning source_claim.player_id, attached.source_id, attached.actor_id
      ), audit as (
        insert into app.audit_events (pod_id, actor_player_id, action, entity_type, entity_id, metadata)
        select ${podId}::uuid, actor_id, 'MEMBER_EXISTING_ACCOUNT_LINKED', 'player', player_id::text,
          jsonb_build_object('sourcePlayerId', source_id) from moved_claim
        returning id
      )
      select exists (select 1 from audit) as linked
    `),
  ]);

  if (!result.rows[0]?.linked) {
    throw new AppError(409, "CONFLICT", "The existing Google account must belong to an active, empty player profile with a verified matching email. Review both profiles in Admin → Users.");
  }
}
