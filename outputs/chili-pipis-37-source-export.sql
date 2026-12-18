-- Run in the Neon SQL Editor on the source branch with 37 Chili Pipis games.
-- Download the query result as JSON. This query only reads the database.
WITH candidate_pods AS (
  SELECT p.id, p.name, p.archived_at, count(g.id) AS total_games,
    count(g.id) FILTER (WHERE g.archived_at IS NULL) AS active_games
  FROM app.pods p LEFT JOIN app.games g ON g.pod_id = p.id
  WHERE lower(regexp_replace(btrim(p.name), '\s+', ' ', 'g')) IN ('chili pipis', 'chilli pipis')
  GROUP BY p.id
), matching_pods AS (
  SELECT id FROM candidate_pods WHERE archived_at IS NULL AND (active_games = 37 OR total_games = 37)
), selected_pod AS (
  SELECT p.* FROM app.pods p JOIN matching_pods matching USING (id)
  WHERE (SELECT count(*) FROM matching_pods) = 1
), owner AS (
  SELECT p.id, lower(btrim(c.email_normalized)) AS email
  FROM private.app_superuser s
  JOIN app.players p ON p.auth_user_id = s.auth_user_id
  JOIN private.player_claim_emails c ON c.player_id = p.id AND c.claimed_at IS NOT NULL
  JOIN neon_auth."user" u ON u.id::text = p.auth_user_id
    AND lower(btrim(u.email)) = c.email_normalized AND u."emailVerified"
  WHERE p.archived_at IS NULL AND EXISTS (
    SELECT 1 FROM neon_auth.account a WHERE a."userId" = u.id AND a."providerId" = 'google'
  )
), memberships AS (
  SELECT m.* FROM app.pod_memberships m JOIN selected_pod p ON p.id = m.pod_id
), games AS (
  SELECT g.* FROM app.games g JOIN selected_pod p ON p.id = g.pod_id
), participants AS (
  SELECT t.* FROM app.game_participants t JOIN games g ON g.id = t.game_id
), decks AS (
  SELECT * FROM app.decks WHERE owner_player_id IN (SELECT player_id FROM memberships)
    OR id IN (SELECT deck_id FROM participants)
), grants AS (
  SELECT a.* FROM app.pod_player_achievements a JOIN selected_pod p ON p.id = a.pod_id
), suppressions AS (
  SELECT a.* FROM app.automatic_achievement_suppressions a JOIN selected_pod p ON p.id = a.pod_id
), rule_snapshots AS (
  SELECT s.* FROM app.game_achievement_rule_snapshots s JOIN games g ON g.id = s.game_id
), fact_snapshots AS (
  SELECT s.* FROM app.game_fact_rule_snapshots s JOIN rule_snapshots r ON r.id = s.snapshot_id
), audit_events AS (
  SELECT a.* FROM app.audit_events a JOIN selected_pod p ON p.id = a.pod_id
), player_ids AS (
  SELECT id FROM owner UNION SELECT created_by_player_id FROM selected_pod
  UNION SELECT player_id FROM memberships UNION SELECT player_id FROM participants
  UNION SELECT owner_player_id FROM decks UNION SELECT created_by_player_id FROM decks
  UNION SELECT winner_player_id FROM games UNION SELECT created_by_player_id FROM games
  UNION SELECT updated_by_player_id FROM games UNION SELECT player_id FROM grants
  UNION SELECT granted_by_player_id FROM grants UNION SELECT revoked_by_player_id FROM grants
  UNION SELECT player_id FROM suppressions UNION SELECT suppressed_by_player_id FROM suppressions
  UNION SELECT actor_player_id FROM audit_events
  UNION SELECT created_by_player_id FROM app.achievements
  UNION SELECT created_by_player_id FROM app.achievement_automation_rules
  UNION SELECT created_by_player_id FROM app.game_modes
)
SELECT current_database() AS database_name,
  current_setting('neon.branch_id', true) AS branch_id,
  coalesce((SELECT jsonb_agg(p ORDER BY p.name, p.id) FROM candidate_pods p), '[]') AS pod_counts,
  CASE WHEN (SELECT count(*) FROM matching_pods) <> 1 THEN 'Expected one active Chili Pipis pod with 37 games'
    WHEN (SELECT count(*) FROM owner) <> 1 THEN 'Expected one verified Google account for the source Superadmin'
    ELSE 'OK' END AS export_status,
  CASE WHEN (SELECT count(*) FROM matching_pods) = 1 AND (SELECT count(*) FROM owner) = 1 THEN jsonb_build_object(
    'captured_at', transaction_timestamp(),
    'source_branch', current_setting('neon.branch_id', true),
    'owner_player_id', (SELECT id FROM owner),
    'owner_email_sha256', (SELECT encode(sha256(convert_to(email, 'UTF8')), 'hex') FROM owner),
    'players', coalesce((SELECT jsonb_agg(to_jsonb(p) || jsonb_build_object('auth_user_id', NULL) ORDER BY p.id)
      FROM app.players p JOIN player_ids ids USING (id)), '[]'),
    'pods', coalesce((SELECT jsonb_agg(p ORDER BY p.id) FROM selected_pod p), '[]'),
    'memberships', coalesce((SELECT jsonb_agg(m ORDER BY m.player_id) FROM memberships m), '[]'),
    'decks', coalesce((SELECT jsonb_agg(d ORDER BY d.id) FROM decks d), '[]'),
    'games', coalesce((SELECT jsonb_agg(g ORDER BY g.played_at, g.id) FROM games g), '[]'),
    'participants', coalesce((SELECT jsonb_agg(t ORDER BY t.game_id, t.player_id) FROM participants t), '[]'),
    'categories', coalesce((SELECT jsonb_agg(c ORDER BY c.display_order, c.name) FROM app.achievement_categories c), '[]'),
    'achievements', coalesce((SELECT jsonb_agg(a ORDER BY a.category, a.display_order, a.code) FROM app.achievements a), '[]'),
    'game_modes', coalesce((SELECT jsonb_agg(g ORDER BY g.display_order, g.code) FROM app.game_modes g), '[]'),
    'automation_rules', coalesce((SELECT jsonb_agg(r ORDER BY r.id) FROM app.achievement_automation_rules r), '[]'),
    'mode_win_rules', coalesce((SELECT jsonb_agg(r ORDER BY r.rule_id) FROM app.game_mode_win_achievement_rules r), '[]'),
    'fact_rules', coalesce((SELECT jsonb_agg(r ORDER BY r.rule_id) FROM app.achievement_game_fact_rules r), '[]'),
    'conditions', coalesce((SELECT jsonb_agg(c ORDER BY c.rule_id, c.display_order) FROM app.achievement_game_fact_conditions c), '[]'),
    'rule_snapshots', coalesce((SELECT jsonb_agg(s ORDER BY s.id) FROM rule_snapshots s), '[]'),
    'fact_snapshots', coalesce((SELECT jsonb_agg(s ORDER BY s.snapshot_id) FROM fact_snapshots s), '[]'),
    'grants', coalesce((SELECT jsonb_agg(a ORDER BY a.player_id, a.achievement_id) FROM grants a), '[]'),
    'suppressions', coalesce((SELECT jsonb_agg(a ORDER BY a.player_id, a.achievement_id) FROM suppressions a), '[]'),
    'audit_events', coalesce((SELECT jsonb_agg(a ORDER BY a.created_at, a.id) FROM audit_events a), '[]')
  ) END AS snapshot;
