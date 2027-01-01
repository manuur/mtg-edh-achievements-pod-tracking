// @vitest-environment node
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { PGlite } from "@electric-sql/pglite";
import { drizzle } from "drizzle-orm/pglite";
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it, vi } from "vitest";
import * as schema from "@/db/schema";
import type { AchievementGameFactCondition, AchievementGameFactRule } from "@/lib/achievement-rules";
import type { UserContext } from "@/lib/auth/server";
import { toAppError } from "@/lib/errors";
import * as env from "@/lib/env";
import { addMemberSchema, createGameSchema } from "@/lib/validation";
import { createGame } from "@/server/games";
import { podLeaderboardMetrics, podMetrics } from "@/server/metrics";
import { addMember, listMembers, updateMember } from "@/server/pods";

let db: PGlite;
vi.mock("@/db/client", () => ({ getDb: () => Object.assign(drizzle(db, { schema }), {
  batch: async (queries: PromiseLike<unknown>[]) => {
    const results = [];
    for (const query of queries) results.push(await query);
    return results;
  },
}) }));
const actor = "10000000-0000-4000-8000-000000000001";
const player = "10000000-0000-4000-8000-000000000002";
const pod = "20000000-0000-4000-8000-000000000001";
const deck = "30000000-0000-4000-8000-000000000001";
const otherDeck = "30000000-0000-4000-8000-000000000002";
const participants = [{ playerId: actor, deckId: deck }, { playerId: player, deckId: otherDeck }];

function userContext(id: string, subject: string): UserContext {
  return {
    user: { id: subject, email: `${subject}@example.test`, name: subject },
    player: { id, displayName: subject, themePreference: "SYSTEM", version: 1 },
    isSuperuser: id === actor,
    accessToken: null,
  };
}

beforeAll(async () => {
  db = new PGlite();
  await db.exec(`CREATE ROLE authenticated; CREATE SCHEMA neon_auth;
    CREATE TABLE neon_auth."user" (id text PRIMARY KEY, email text, "emailVerified" boolean NOT NULL DEFAULT false);
    CREATE TABLE neon_auth.account ("userId" text REFERENCES neon_auth."user"(id), "providerId" text NOT NULL);`);
  const journal = JSON.parse(readFileSync(resolve("drizzle/meta/_journal.json"), "utf8")) as { entries: { tag: string }[] };
  for (const migration of journal.entries) {
    const source = readFileSync(resolve(`drizzle/${migration.tag}.sql`), "utf8");
    try {
      await db.transaction(async (tx) => {
        for (const statement of source.split("--> statement-breakpoint")) if (statement.trim()) await tx.exec(statement);
      });
    } catch (cause) {
      throw new Error(`Migration ${migration.tag} failed`, { cause });
    }
  }
  await db.exec(`
    INSERT INTO app.players (id, display_name, auth_user_id) VALUES
      ('${actor}', 'Admin', 'admin-sub'), ('${player}', 'Player', 'player-sub');
    INSERT INTO private.app_superuser (auth_user_id) VALUES ('admin-sub');
    INSERT INTO app.pods (id, name, timezone, created_by_player_id) VALUES ('${pod}', 'Test POD', 'UTC', '${actor}');
    INSERT INTO app.pod_memberships (pod_id, player_id, role) VALUES ('${pod}', '${actor}', 'ADMIN'), ('${pod}', '${player}', 'GUEST');
    INSERT INTO app.decks (id, owner_player_id, name, bracket, power_level, commander_cmc, color_identity, created_by_player_id)
    VALUES ('${deck}', '${actor}', 'Winner deck', 3, 6.70, 3, ARRAY['R','G'], '${actor}'),
      ('${otherDeck}', '${player}', 'Other deck', 3, NULL, NULL, NULL, '${actor}');
  `);
}, 30000);

afterAll(async () => { await db?.close(); });
beforeEach(async () => { await db.exec("BEGIN"); });
afterEach(async () => { await db.exec("ROLLBACK"); });

async function achievement(code: string, rules: AchievementGameFactRule[]) {
  const result = await db.query<{ id: string }>(
    "SELECT id FROM private.create_achievement_with_rules($1::uuid, $2, $2, '', 'General', 0, $3::jsonb)",
    [actor, code, JSON.stringify(rules)],
  );
  return result.rows[0].id;
}

function rule(...conditions: AchievementGameFactCondition[]): AchievementGameFactRule { return { recipient: "WINNER", conditions }; }

async function game(playedAt: string, winner = actor) {
  const result = await db.query<{ id: string }>(
    "SELECT api.create_game($1::uuid,$2::uuid,$3::timestamptz,'FREE_FOR_ALL',NULL,'WIN',ARRAY[$4::uuid],'',gen_random_uuid(),$5::jsonb) AS id",
    [pod, actor, playedAt, winner, JSON.stringify(participants)],
  );
  return result.rows[0].id;
}

async function grants(achievementId: string) {
  return (await db.query<{ player_id: string; game_id: string; grant_source: string; revoked_at: string | null; revocation_source: string | null }>(
    "SELECT player_id,game_id,grant_source,revoked_at,revocation_source FROM app.pod_player_achievements WHERE achievement_id=$1::uuid", [achievementId],
  )).rows;
}

describe.sequential("authenticated game creation", () => {
  const context = { ...userContext(actor, "admin-sub"), accessToken: "test-token" };
  const input = createGameSchema.parse({
    playedAt: "2026-12-31T15:57:00.000Z",
    gameMode: "FREE_FOR_ALL",
    resultKind: "WIN",
    winnerPlayerIds: [player],
    participants,
    idempotencyKey: crypto.randomUUID(),
  });

  beforeEach(() => {
    vi.spyOn(env, "getServerEnv").mockReturnValue({
      ...env.getServerEnv(),
      NEON_DATA_API_URL: "https://test.invalid/neondb/rest/v1",
    });
    vi.spyOn(console, "warn").mockImplementation(() => {});
  });
  afterEach(() => { vi.restoreAllMocks(); });

  it("recovers from a Data API 404 and reuses the original key on retry", async () => {
    const fetchMock = vi.spyOn(globalThis, "fetch").mockImplementation(async () =>
      Response.json({ code: "PGRST202", message: "Function not found" }, { status: 404 })
    );
    const game = await createGame(context, pod, input, "first");
    const retry = await createGame(context, pod, input, "retry");
    expect(retry.id).toBe(game.id);
    expect(game.idempotencyKey).toBe(input.idempotencyKey);
    expect(game.winners).toMatchObject([{ playerId: player }]);
    expect(JSON.parse(String(fetchMock.mock.calls[0][1]?.body)).p_idempotency_key).toBe(game.idempotencyKey);
    expect(JSON.parse(vi.mocked(console.warn).mock.calls[0][0])).toEqual({
      requestId: "first", rpc: "create_game", status: 404, databaseCode: "PGRST202",
    });
  });

  it("rejects an actor mismatch on the SQL fallback", async () => {
    vi.spyOn(globalThis, "fetch").mockResolvedValue(Response.json({ code: "PGRST202" }, { status: 404 }));
    const mismatched = { ...context, user: { ...context.user, id: "player-sub" } };
    await expect(createGame(mismatched, pod, input, "mismatch")).rejects.toMatchObject({ status: 403 });
  });

  it.each([[403, "42501"], [422, "23514"], [409, "23505"], [500, "XX000"]] as const)(
    "propagates a %i error without retrying the write",
    async (status, code) => {
      vi.spyOn(globalThis, "fetch").mockResolvedValue(Response.json({ code, message: "Rejected" }, { status }));
      await expect(createGame(context, pod, input, "rejected")).rejects.toMatchObject({ status });
      expect((await db.query("SELECT id FROM app.games")).rows).toHaveLength(0);
    },
  );
});

describe.sequential("configurable automation database transactions", () => {
  it("applies the entire migration chain and exposes rules read-only", async () => {
    const result = await db.query<{ allowed: boolean }>(`SELECT
      has_table_privilege('authenticated','api.achievement_game_fact_rules','SELECT')
      AND NOT has_table_privilege('authenticated','app.game_fact_rule_snapshots','INSERT')
      AND NOT has_table_privilege('authenticated','app.achievement_game_fact_conditions','UPDATE')
      AND NOT has_function_privilege('authenticated','private.set_achievement_game_fact_rules(uuid,uuid,jsonb)','EXECUTE')
      AND NOT has_function_privilege('authenticated','private.update_achievement_with_rules(uuid,uuid,text,text,text,text,integer,timestamptz,integer,jsonb)','EXECUTE') AS allowed`);
    expect(result.rows[0].allowed).toBe(true);
  });

  it("replays migration 0013 over existing rule data and removes legacy write permissions", async () => {
    const id = await achievement("migration-replay", [rule({ fact: "COMMANDER_CMC", operator: "EQ", value: 3 })]);
    const gameId = await game("2026-08-20T20:00:00Z");
    await db.exec(`
      CREATE POLICY achievement_game_fact_rules_superuser_write ON app.achievement_game_fact_rules
      FOR ALL USING (private.is_superuser()) WITH CHECK (private.is_superuser());
      GRANT EXECUTE ON FUNCTION private.create_achievement_with_rules(uuid,text,text,text,text,integer,jsonb) TO authenticated;
    `);

    const source = readFileSync(resolve("drizzle/0013_configurable_achievement_rules.sql"), "utf8");
    for (const statement of source.split("--> statement-breakpoint")) {
      if (statement.trim()) await db.exec(statement);
    }

    expect(await grants(id)).toMatchObject([{ player_id: actor, game_id: gameId, revoked_at: null }]);
    const result = await db.query<{ safe: boolean }>(`SELECT
      NOT has_function_privilege('authenticated','private.create_achievement_with_rules(uuid,text,text,text,text,integer,jsonb)','EXECUTE')
      AND NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname='app' AND policyname='achievement_game_fact_rules_superuser_write'
      ) AS safe`);
    expect(result.rows[0].safe).toBe(true);
  });

  it("validates typed numeric, color, boolean, and null combinations in PostgreSQL", async () => {
    const valid = [
      { fact: "COMMANDER_CMC", operator: "EQ", value: 0 },
      { fact: "COMMANDER_CMC", operator: "GTE", value: 3 },
      { fact: "DECK_POWER_LEVEL", operator: "BETWEEN", value: [6.70, 6.79] },
      { fact: "COLOR_IDENTITY", operator: "EXACTLY", value: ["R", "G"] },
      { fact: "COLOR_IDENTITY", operator: "IS_COLORLESS" },
      { fact: "COMMANDER_CMC", operator: "IS_UNKNOWN" },
      { fact: "HAS_COMPANION", operator: "EQ", value: true },
    ];
    for (const condition of valid) await db.query("SELECT private.validate_game_fact_conditions($1::jsonb)", [JSON.stringify([condition])]);
    const invalid = [
      { fact: "COMMANDER_CMC", operator: "EQ", value: 3.5 },
      { fact: "COMMANDER_CMC", operator: "EQ", value: -1 },
      { fact: "COMMANDER_CMC", operator: "EQ", value: "3" },
      { fact: "GAME_MODE", operator: "LT", value: "FREE_FOR_ALL" },
      { fact: "COLOR_IDENTITY", operator: "EXACTLY", value: ["G", "R"] },
      { fact: "COLOR_IDENTITY", operator: "CONTAINS_ALL", value: ["R", "R"] },
      { fact: "COMMANDER_CMC", operator: "IS_UNKNOWN", value: 3 },
      { fact: "HAS_COMPANION", operator: "EQ", value: "true" },
    ];
    for (const condition of invalid) {
      await db.exec("SAVEPOINT invalid_condition");
      await expect(db.query("SELECT private.validate_game_fact_conditions($1::jsonb)", [JSON.stringify([condition])])).rejects.toThrow();
      await db.exec("ROLLBACK TO invalid_condition");
    }
  });

  it("awards once across overlapping OR rules, checks every AND condition, and preserves earliest evidence", async () => {
    const id = await achievement("cmc-three", [
      rule({ fact: "COMMANDER_CMC", operator: "EQ", value: 3 }, { fact: "PLAYER_COUNT", operator: "EQ", value: 2 }),
      rule({ fact: "COLOR_IDENTITY", operator: "EXACTLY", value: ["R", "G"] }),
    ]);
    const first = await game("2026-08-20T20:00:00Z");
    await game("2026-08-22T20:00:00Z");
    expect(await grants(id)).toMatchObject([{ player_id: actor, game_id: first, grant_source: "AUTOMATIC", revoked_at: null }]);
    const earlier = await game("2026-08-18T20:00:00Z");
    expect(await grants(id)).toMatchObject([{ game_id: earlier }]);
    await db.query("SELECT api.set_game_archived($1::uuid,$2::uuid,$3::uuid,1,true)", [earlier, pod, actor]);
    expect(await grants(id)).toMatchObject([{ game_id: first }]);
    await db.query("SELECT api.set_game_archived($1::uuid,$2::uuid,$3::uuid,2,false)", [earlier, pod, actor]);
    expect(await grants(id)).toMatchObject([{ game_id: earlier }]);
  });

  it("snapshots unmatched rules and re-evaluates corrected winners without using later rule edits", async () => {
    const id = await achievement("cmc-correction", [rule({ fact: "COMMANDER_CMC", operator: "EQ", value: 3 })]);
    const gameId = await game("2026-08-24T20:00:00Z", player);
    expect(await grants(id)).toEqual([]);
    await db.query("SELECT private.set_achievement_game_fact_rules($1::uuid,$2::uuid,$3::jsonb)", [actor, id, JSON.stringify([rule({ fact: "COMMANDER_CMC", operator: "EQ", value: 9 })])]);
    await db.query("SELECT api.update_game($1::uuid,$2::uuid,$3::uuid,1,'2026-08-24T20:00:00Z','FREE_FOR_ALL',NULL,'WIN',ARRAY[$3::uuid],'',$4::jsonb)", [gameId, pod, actor, JSON.stringify(participants)]);
    expect(await grants(id)).toMatchObject([{ player_id: actor, game_id: gameId, revoked_at: null }]);
    await db.query("SELECT api.set_game_archived($1::uuid,$2::uuid,$3::uuid,2,true)", [gameId, pod, actor]);
    expect(await grants(id)).toMatchObject([{ revocation_source: "AUTOMATIC" }]);
    await db.query("SELECT api.set_game_archived($1::uuid,$2::uuid,$3::uuid,3,false)", [gameId, pod, actor]);
    expect(await grants(id)).toMatchObject([{ revoked_at: null }]);
    const later = await game("2026-08-25T20:00:00Z");
    expect(await grants(id)).toMatchObject([{ game_id: gameId }]);
    const match = await db.query<{ matches: boolean }>("SELECT private.automatic_achievement_snapshot_matches(id,$2::uuid) AS matches FROM app.game_achievement_rule_snapshots WHERE game_id=$1::uuid AND achievement_id=$3::uuid", [later, actor, id]);
    expect(match.rows[0].matches).toBe(false);
  });

  it("rejects non-superadmin rule mutations and rolls back invalid achievement creation", async () => {
    // Each rejected statement runs outside the surrounding test transaction,
    // so PostgreSQL can roll back its changes without aborting later assertions.
    await db.exec("ROLLBACK");
    await expect(db.query("SELECT private.create_achievement_with_rules($1::uuid,'forged','Forged','','General',0,'[]')", [player])).rejects.toThrow("superadmin");
    await expect(achievement("invalid-rules", [rule({ fact: "COMMANDER_CMC", operator: "EQ", value: -1 })])).rejects.toThrow();
    const result = await db.query("SELECT id FROM app.achievements WHERE code IN ('forged','invalid-rules')");
    expect(result.rows).toEqual([]);
  });

  it("honors exact decimals and inclusive power boundaries", async () => {
    const rangeId = await achievement("power-range", [rule({ fact: "DECK_POWER_LEVEL", operator: "BETWEEN", value: [6.70, 6.79] })]);
    const exactId = await achievement("power-exact", [rule({ fact: "DECK_POWER_LEVEL", operator: "EQ", value: 6.66 })]);
    for (const [power, range, exact] of [[6.69, false, false], [6.70, true, false], [6.79, true, false], [6.80, false, false], [6.66, false, true], [null, false, false]] as const) {
      await db.query("UPDATE app.decks SET power_level=$1 WHERE id=$2::uuid", [power, deck]);
      const gameId = await game("2026-09-01T20:00:00Z");
      const result = await db.query<{ achievement_id: string; matches: boolean }>(
        "SELECT achievement_id,private.automatic_achievement_snapshot_matches(id,$2::uuid) AS matches FROM app.game_achievement_rule_snapshots WHERE game_id=$1::uuid", [gameId, actor],
      );
      expect(result.rows.find((row) => row.achievement_id === rangeId)?.matches).toBe(range);
      expect(result.rows.find((row) => row.achievement_id === exactId)?.matches).toBe(exact);
    }
  });

  it("distinguishes exact, contained, colorless, and unknown identities", async () => {
    const cases = [
      ["gruul", { fact: "COLOR_IDENTITY", operator: "EXACTLY", value: ["R", "G"] }],
      ["red-green", { fact: "COLOR_IDENTITY", operator: "CONTAINS_ALL", value: ["R", "G"] }],
      ["blue-or-black", { fact: "COLOR_IDENTITY", operator: "CONTAINS_ANY", value: ["U", "B"] }],
      ["no-white", { fact: "COLOR_IDENTITY", operator: "EXCLUDES_ALL", value: ["W"] }],
      ["colorless", { fact: "COLOR_IDENTITY", operator: "IS_COLORLESS" }],
      ["unknown-color", { fact: "COLOR_IDENTITY", operator: "IS_UNKNOWN" }],
      ["two-colors", { fact: "COLOR_COUNT", operator: "EQ", value: 2 }],
    ] as const;
    const ids = await Promise.all(cases.map(([code, condition]) => achievement(code, [rule(condition as AchievementGameFactCondition)])));
    for (const [identity, expected] of [
      [["R", "G"], [true, true, false, true, false, false, true]],
      [["U", "R", "G"], [false, true, true, true, false, false, false]],
      [["W", "U", "B", "R", "G"], [false, true, true, false, false, false, false]],
      [["R"], [false, false, false, true, false, false, false]],
      [[], [false, false, false, true, true, false, false]],
      [null, [false, false, false, false, false, true, false]],
    ] as [string[] | null, boolean[]][]) {
      await db.query("UPDATE app.decks SET color_identity=$1::text[] WHERE id=$2::uuid", [identity, deck]);
      const gameId = await game("2026-09-02T20:00:00Z");
      const result = await db.query<{ achievement_id: string; matches: boolean }>(
        "SELECT achievement_id,private.automatic_achievement_snapshot_matches(id,$2::uuid) AS matches FROM app.game_achievement_rule_snapshots WHERE game_id=$1::uuid", [gameId, actor],
      );
      ids.forEach((id, index) => expect(result.rows.find((row) => row.achievement_id === id)?.matches).toBe(expected[index]));
    }
  });

  it("requires all AND conditions, awards any OR group, and never awards draws or non-winners", async () => {
    const id = await achievement("and-or", [
      rule({ fact: "GAME_MODE", operator: "EQ", value: "PENTAGON" }, { fact: "PLAYER_COUNT", operator: "EQ", value: 2 }),
      rule({ fact: "COMMANDER_CMC", operator: "IS_UNKNOWN" }),
    ]);
    await game("2026-09-03T20:00:00Z");
    expect(await grants(id)).toEqual([]);
    await db.query("SELECT api.create_game($1::uuid,$2::uuid,'2026-09-03T20:00:00Z','FREE_FOR_ALL',NULL,'DRAW',ARRAY[]::uuid[],'',gen_random_uuid(),$3::jsonb)", [pod, actor, JSON.stringify(participants)]);
    expect(await grants(id)).toEqual([]);
    const qualifying = await game("2026-09-04T20:00:00Z", player);
    expect(await grants(id)).toMatchObject([{ player_id: player, game_id: qualifying }]);
  });

  it("keeps flags from game time and captures current metadata only for a replacement deck", async () => {
    const id = await achievement("deck-traits", [rule(
      { fact: "HAS_PARTNER_COMMANDERS", operator: "EQ", value: true },
      { fact: "HAS_COMPANION", operator: "EQ", value: true },
      { fact: "HAS_BACKGROUND", operator: "EQ", value: true },
    )]);
    const gameId = await game("2026-09-05T20:00:00Z");
    await db.exec(`UPDATE app.decks SET has_partner_commanders=true,has_companion=true,has_background=true WHERE id='${deck}'`);
    await db.query("SELECT api.update_game($1::uuid,$2::uuid,$3::uuid,1,'2026-09-05T20:00:00Z','FREE_FOR_ALL',NULL,'WIN',ARRAY[$3::uuid],'',$4::jsonb)", [gameId, pod, actor, JSON.stringify(participants)]);
    expect(await grants(id)).toEqual([]);
    const replacement = "30000000-0000-4000-8000-000000000003";
    await db.exec(`INSERT INTO app.decks (id,owner_player_id,name,bracket,created_by_player_id,has_partner_commanders,has_companion,has_background) VALUES ('${replacement}','${actor}','Replacement',3,'${actor}',true,true,true)`);
    await db.query("SELECT api.update_game($1::uuid,$2::uuid,$3::uuid,2,'2026-09-05T20:00:00Z','FREE_FOR_ALL',NULL,'WIN',ARRAY[$3::uuid],'',$4::jsonb)", [gameId, pod, actor, JSON.stringify([{ playerId: actor, deckId: replacement }, participants[1]])]);
    expect(await grants(id)).toMatchObject([{ player_id: actor, game_id: gameId }]);
  });

  it("never retroactively snapshots rules and preserves manual grants and staff revocations", async () => {
    const oldGame = await game("2026-09-06T20:00:00Z");
    const id = await achievement("future-only", [rule({ fact: "COMMANDER_CMC", operator: "EQ", value: 3 })]);
    await db.query("SELECT api.update_game($1::uuid,$2::uuid,$3::uuid,1,'2026-09-06T20:00:00Z','FREE_FOR_ALL',NULL,'WIN',ARRAY[$3::uuid],'',$4::jsonb)", [oldGame, pod, actor, JSON.stringify(participants)]);
    expect(await grants(id)).toEqual([]);
    await db.exec(`INSERT INTO app.pod_player_achievements (pod_id,player_id,achievement_id,game_id,granted_by_player_id) VALUES ('${pod}','${actor}','${id}','${oldGame}','${actor}')`);
    await game("2026-09-07T20:00:00Z");
    expect(await grants(id)).toMatchObject([{ grant_source: "MANUAL", game_id: oldGame }]);
    const suppressedId = await achievement("suppressed", [rule({ fact: "COMMANDER_CMC", operator: "EQ", value: 3 })]);
    await game("2026-09-08T20:00:00Z");
    await db.exec(`
      UPDATE app.pod_player_achievements SET revoked_at=now(),revoked_by_player_id='${actor}',revocation_source='MANUAL' WHERE achievement_id='${suppressedId}';
      INSERT INTO app.automatic_achievement_suppressions (pod_id,player_id,achievement_id,suppressed_by_player_id) VALUES ('${pod}','${actor}','${suppressedId}','${actor}');
    `);
    await game("2026-09-09T20:00:00Z");
    expect(await grants(suppressedId)).toMatchObject([{ revocation_source: "MANUAL" }]);
  });

  it("evaluates Asterisk, Heroes, and every Monarchy winning role independently", async () => {
    const ids = Array.from({ length: 6 }, (_, index) => `10000000-0000-4000-8000-${String(index + 1).padStart(12, "0")}`);
    const deckIds = [deck, otherDeck, ...ids.slice(2).map((_, index) => `30000000-0000-4000-8000-${String(index + 3).padStart(12, "0")}`)];
    for (let index = 2; index < ids.length; index++) {
      await db.query("INSERT INTO app.players (id,display_name,auth_user_id) VALUES ($1::uuid,$2,$3)", [ids[index], `Player ${index}`, `sub-${index}`]);
      await db.query("INSERT INTO app.pod_memberships (pod_id,player_id,role) VALUES ($1::uuid,$2::uuid,'GUEST')", [pod, ids[index]]);
      await db.query("INSERT INTO app.decks (id,owner_player_id,name,bracket,commander_cmc,created_by_player_id) VALUES ($1::uuid,$2::uuid,$3,3,3,$4::uuid)", [deckIds[index], ids[index], `Deck ${index}`, actor]);
    }
    const genericId = await achievement("all-cowinners", [rule({ fact: "COMMANDER_CMC", operator: "EQ", value: 3 })]);
    for (const [mode, roles] of [["ARCHENEMY", ["ARCHENEMY", "HERO"]], ["MONARCHY", ["KING", "KINGSGUARD", "TRAITOR", "BANDIT"]]] as const) {
      const mappings = [];
      for (const role of roles) mappings.push({ winnerRole: role, achievementId: await achievement(`${mode.toLowerCase()}-${role.toLowerCase()}`, []) });
      await db.query("SELECT private.set_game_mode_win_achievement_rules($1::uuid,$2,$3::jsonb)", [actor, mode, JSON.stringify(mappings)]);
    }
    const monarchyRoles = ["KING", "KINGSGUARD", "TRAITOR", "BANDIT", "BANDIT", "BANDIT"];
    for (const [mode, winners, banditRule] of [
      ["ASTERISK", [ids[0], ids[3]], null],
      ["ARCHENEMY", ids.slice(1), null],
      ["MONARCHY", ids.slice(0, 2), "ALL_BANDITS"],
      ["MONARCHY", [ids[2]], "ALL_BANDITS"],
      ["MONARCHY", ids.slice(3), "ALL_BANDITS"],
      ["MONARCHY", [ids[4]], "SURVIVING_BANDITS"],
    ] as [string, string[], string | null][]) {
      const table = ids.map((playerId, index) => ({ playerId, deckId: deckIds[index], seatPosition: mode === "ASTERISK" ? index + 1 : null, modeRole: mode === "ARCHENEMY" ? index === 0 ? "ARCHENEMY" : "HERO" : mode === "MONARCHY" ? monarchyRoles[index] : null }));
      const result = await db.query<{ id: string }>("SELECT api.create_game($1::uuid,$2::uuid,'2026-09-10T20:00:00Z',$3,$4::app.monarchy_bandit_rule,'WIN',$5::uuid[],'',gen_random_uuid(),$6::jsonb) AS id", [pod, actor, mode, banditRule, winners, JSON.stringify(table)]);
      const evidence = await db.query<{ player_id: string; matches: boolean }>("SELECT participant.player_id,private.automatic_achievement_snapshot_matches(snapshot.id,participant.player_id) AS matches FROM app.game_achievement_rule_snapshots snapshot JOIN app.game_participants participant ON participant.game_id=snapshot.game_id WHERE snapshot.game_id=$1::uuid AND snapshot.achievement_id=$2::uuid", [result.rows[0].id, genericId]);
      for (const row of evidence.rows) expect(row.matches).toBe(winners.includes(row.player_id) && row.player_id !== player);
    }
  });

  it("enforces POD visibility and prevents forged direct snapshots, grants, and rule writes", async () => {
    const id = await achievement("secure-rule", [rule({ fact: "COMMANDER_CMC", operator: "EQ", value: 3 })]);
    const gameId = await game("2026-09-11T20:00:00Z");
    await db.exec("SET LOCAL ROLE authenticated; SELECT set_config('request.jwt.claim.sub','player-sub',true)");
    expect((await db.query("SELECT * FROM api.achievement_game_fact_rules")).rows).toHaveLength(1);
    expect((await db.query("SELECT * FROM app.game_fact_rule_snapshots")).rows).toHaveLength(1);
    for (const query of [
      `INSERT INTO app.game_achievement_rule_snapshots (game_id,game_mode_code,achievement_id,rule_type) VALUES ('${gameId}','FREE_FOR_ALL','${id}','GAME_FACT')`,
      `INSERT INTO app.pod_player_achievements (pod_id,player_id,achievement_id,game_id,granted_by_player_id) VALUES ('${pod}','${player}','${id}','${gameId}','${player}')`,
      "UPDATE app.achievement_game_fact_conditions SET condition_value='7'",
      `SELECT api.set_game_archived('${gameId}','${pod}','${player}',1,true)`,
    ]) {
      await db.exec("SAVEPOINT forged_write");
      await expect(db.exec(query)).rejects.toThrow();
      await db.exec("ROLLBACK TO forged_write");
    }
    await db.exec(`RESET ROLE; UPDATE app.pod_memberships SET status='ARCHIVED',archived_at=now() WHERE pod_id='${pod}' AND player_id='${player}'; SET LOCAL ROLE authenticated`);
    expect((await db.query("SELECT * FROM app.game_fact_rule_snapshots")).rows).toEqual([]);
    expect((await db.query("SELECT * FROM api.games")).rows).toEqual([]);
  });
});

describe.sequential("POD member and invitee management", () => {
  const admin = userContext(actor, "admin-sub");
  const guest = userContext(player, "player-sub");

  it("adds an unclaimed invited player and lets the Admin make them a regular Guest", async () => {
    const { playerId } = await addMember(admin, pod, addMemberSchema.parse({ displayName: "Occasional player", membershipType: "INVITED" }));
    const added = (await listMembers(guest, pod)).find((member) => member.playerId === playerId)!;
    expect(added).toMatchObject({ claimed: false, membershipType: "INVITED", role: "GUEST" });

    await expect(updateMember(admin, pod, playerId, { version: added.version, membershipType: "REGULAR" }))
      .resolves.toMatchObject({ membershipType: "REGULAR", role: "GUEST" });
    await expect(updateMember(admin, pod, playerId, { version: added.version, membershipType: "INVITED" }))
      .rejects.toMatchObject({ status: 409 });
  });

  it("preserves invited players' results while ranking regular members", async () => {
    await updateMember(admin, pod, player, { version: 1, membershipType: "INVITED" });
    await game("2026-09-11T20:00:00Z", player);
    expect((await podMetrics(admin, pod)).leaders).toEqual(expect.arrayContaining([
      expect.objectContaining({ player_id: player, wins: 1 }),
    ]));
    expect((await podLeaderboardMetrics(admin, pod)).leaders).toEqual([
      expect.objectContaining({ player_id: actor, games: 1, wins: 0 }),
    ]);

    await updateMember(admin, pod, player, { version: 2, membershipType: "REGULAR" });
    expect((await podLeaderboardMetrics(admin, pod)).leaders).toEqual(expect.arrayContaining([
      expect.objectContaining({ player_id: player, wins: 1 }),
    ]));
  });

  it("allows the authenticated Admin to add an invitee through the membership RPC", async () => {
    await db.exec("SET LOCAL ROLE authenticated; SELECT set_config('request.jwt.claim.sub','admin-sub',true)");
    const { rows: [invited] } = await db.query<{ id: string }>(
      "SELECT api.add_pod_member($1,$2,'Invited player',NULL,'GUEST','INVITED') AS id",
      [pod, actor],
    );
    const membership = await db.query("SELECT role, membership_type FROM api.pod_memberships WHERE player_id=$1", [invited.id]);
    expect(membership.rows).toEqual([{ role: "GUEST", membership_type: "INVITED" }]);
  });

  it("binds claim-email changes to the signed-in Admin and audits a successful save", async () => {
    const { playerId } = await addMember(admin, pod, addMemberSchema.parse({ displayName: "Unclaimed player" }));
    const input = { claimEmail: "new-player@example.test", version: 1 };

    await expect(updateMember({ ...admin, user: guest.user }, pod, playerId, input))
      .rejects.toMatchObject({ status: 403 });
    await expect(updateMember(admin, pod, playerId, input)).resolves.toMatchObject({ playerId, version: 1 });

    const claim = await db.query("SELECT email_normalized, claimed_at FROM private.player_claim_emails WHERE player_id = $1", [playerId]);
    expect(claim.rows).toEqual([{ email_normalized: input.claimEmail, claimed_at: null }]);
    const audit = await db.query("SELECT actor_player_id FROM app.audit_events WHERE pod_id = $1 AND entity_id = $2 AND action = 'MEMBER_CLAIM_EMAIL_SET'", [pod, playerId]);
    expect(audit.rows).toEqual([{ actor_player_id: admin.player.id }]);
  });

  it("links an empty verified Google profile to a historical player only for the Superadmin", async () => {
    const email = "existing-login@example.test";
    const { playerId: target } = await addMember(admin, pod, addMemberSchema.parse({ displayName: "Historical player", email: "pending@example.test" }));
    const { rows: [source] } = await db.query<{ id: string }>(
      "INSERT INTO app.players (display_name, auth_user_id, theme_preference) VALUES ('New login', 'existing-login', 'DARK') RETURNING id",
    );
    await db.query('INSERT INTO neon_auth."user" (id,email,"emailVerified") VALUES ($1,$2,true)', ["existing-login", email]);
    await db.query('INSERT INTO neon_auth.account ("userId","providerId") VALUES ($1,\'google\')', ["existing-login"]);
    await db.query("INSERT INTO private.player_claim_emails (player_id,email_normalized,claimed_at) VALUES ($1,$2,now())", [source.id, email]);
    await db.query("INSERT INTO app.audit_events (actor_player_id,action,entity_type,entity_id) VALUES ($1::uuid,'PROFILE_CREATED','player',$1::uuid::text)", [source.id]);
    const { rows: [historicalDeck] } = await db.query<{ id: string }>(
      "INSERT INTO app.decks (owner_player_id,name,bracket,created_by_player_id) VALUES ($1,'Historical deck',2,$2) RETURNING id",
      [target, actor],
    );

    await db.exec("SAVEPOINT duplicate_email");
    await expect(updateMember(admin, pod, target, { version: 1, claimEmail: email }).catch(toAppError))
      .resolves.toMatchObject({ status: 409, code: "CLAIM_EMAIL_IN_USE" });
    await db.exec("ROLLBACK TO duplicate_email");

    const link = { version: 1, claimEmail: email, linkExistingAccount: true as const };
    await expect(updateMember({ ...admin, isSuperuser: false }, pod, target, link)).rejects.toMatchObject({ status: 403 });
    await db.query("INSERT INTO app.pod_memberships (pod_id,player_id,role) VALUES ($1,$2,'GUEST')", [pod, source.id]);
    await expect(updateMember(admin, pod, target, link)).rejects.toMatchObject({ status: 409 });
    expect((await db.query("SELECT auth_user_id FROM app.players WHERE id=$1", [source.id])).rows).toEqual([{ auth_user_id: "existing-login" }]);
    await db.query("DELETE FROM app.pod_memberships WHERE pod_id=$1 AND player_id=$2", [pod, source.id]);

    await updateMember(admin, pod, target, link);
    expect((await db.query("SELECT auth_user_id,display_name,theme_preference FROM app.players WHERE id=$1", [target])).rows)
      .toEqual([{ auth_user_id: "existing-login", display_name: "Historical player", theme_preference: "DARK" }]);
    expect((await db.query("SELECT auth_user_id,archived_at IS NOT NULL AS archived FROM app.players WHERE id=$1", [source.id])).rows)
      .toEqual([{ auth_user_id: null, archived: true }]);
    expect((await db.query("SELECT player_id,email_normalized FROM private.player_claim_emails WHERE player_id IN ($1,$2)", [source.id, target])).rows)
      .toEqual([{ player_id: target, email_normalized: email }]);
    expect((await db.query("SELECT owner_player_id FROM app.decks WHERE id=$1", [historicalDeck.id])).rows).toEqual([{ owner_player_id: target }]);
    expect((await db.query('SELECT "userId" FROM neon_auth.account WHERE "userId"=$1', ["existing-login"])).rows).toEqual([{ userId: "existing-login" }]);
    await updateMember(admin, pod, target, link);
    expect((await db.query("SELECT entity_id FROM app.audit_events WHERE action='MEMBER_EXISTING_ACCOUNT_LINKED'")).rows)
      .toEqual([{ entity_id: target }]);
  });

  it("blocks Guests, Editors and conversion of the final Admin", async () => {
    await expect(updateMember(guest, pod, player, { version: 1, membershipType: "INVITED" }))
      .rejects.toMatchObject({ status: 403 });
    await updateMember(admin, pod, player, { version: 1, role: "EDITOR" });
    await expect(updateMember(guest, pod, player, { version: 2, membershipType: "INVITED" }))
      .rejects.toMatchObject({ status: 403 });
    await expect(updateMember(admin, pod, actor, { version: 1, membershipType: "INVITED" }))
      .rejects.toMatchObject({ status: 409 });

    await db.exec("SET LOCAL ROLE authenticated; SELECT set_config('request.jwt.claim.sub','player-sub',true)");
    const denied = await db.query(
      "UPDATE app.pod_memberships SET membership_type='INVITED', role='GUEST' WHERE pod_id=$1 AND player_id=$2 RETURNING player_id",
      [pod, player],
    );
    expect(denied.rows).toEqual([]);
    await expect(db.query("SELECT api.add_pod_member($1,$2,'Unauthorized invitee',NULL,'GUEST','INVITED')", [pod, player]))
      .rejects.toThrow("administrator role is required");
  });
});
