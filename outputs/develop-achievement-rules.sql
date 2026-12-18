-- Run on the Neon database used by the Vercel develop preview.
-- Each mapped achievement gets one rule based on the winner's recorded deck.
-- A different existing configurable rule is replaced. Matching rules are skipped.
DO $configure_achievements$
DECLARE
  actor_id uuid;
  target record;
  achievement app.achievements%ROWTYPE;
  updated_id uuid;
  rule_matches boolean;
BEGIN
  IF to_regprocedure('private.update_achievement_with_rules(uuid,uuid,text,text,text,text,integer,timestamptz,integer,jsonb)') IS NULL THEN
    RAISE EXCEPTION 'Apply migrations 0012 and 0013 to this database first.';
  END IF;

  SELECT player.id INTO actor_id
  FROM private.app_superuser AS superadmin
  JOIN app.players AS player ON player.auth_user_id = superadmin.auth_user_id
  WHERE player.archived_at IS NULL;

  IF actor_id IS NULL THEN
    RAISE EXCEPTION 'This database needs an active app Superadmin to record the updates.';
  END IF;

  FOR target IN
    SELECT code, category, fact, comparison, value::jsonb AS expected_value
    FROM (VALUES
      ('baby-steps',        'CMC', 'COMMANDER_CMC', 'EQ', '1'),
      ('almost-a-kid',      'CMC', 'COMMANDER_CMC', 'EQ', '2'),
      ('kiddo',             'CMC', 'COMMANDER_CMC', 'EQ', '3'),
      ('kinda-grown',       'CMC', 'COMMANDER_CMC', 'EQ', '4'),
      ('adult',             'CMC', 'COMMANDER_CMC', 'EQ', '5'),
      ('getting-big',       'CMC', 'COMMANDER_CMC', 'EQ', '6'),
      ('bigger-now',        'CMC', 'COMMANDER_CMC', 'EQ', '7'),
      ('big-boys',          'CMC', 'COMMANDER_CMC', 'EQ', '9'),
      ('emrakul-much',      'CMC', 'COMMANDER_CMC', 'GT', '10'),

      ('monowhite',     'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W"]'),
      ('monoblue',      'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["U"]'),
      ('monoblack',     'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["B"]'),
      ('monored',       'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["R"]'),
      ('monogreen',     'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["G"]'),
      ('azorius',       'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","U"]'),
      ('boros',         'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","R"]'),
      ('dimir',         'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["U","B"]'),
      ('golgari',       'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["B","G"]'),
      ('gruul',         'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["R","G"]'),
      ('izzet',         'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["U","R"]'),
      ('orzhov',        'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","B"]'),
      ('rakdos',        'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["B","R"]'),
      ('selesnya',      'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","G"]'),
      ('simic',         'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["U","G"]'),
      ('abzan',         'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","B","G"]'),
      ('bant',          'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","U","G"]'),
      ('esper',         'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","U","B"]'),
      ('grixis',        'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["U","B","R"]'),
      ('jeskai',        'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","U","R"]'),
      ('jund',          'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["B","R","G"]'),
      ('mardu',         'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","B","R"]'),
      ('naya',          'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","R","G"]'),
      ('sultai',        'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["U","B","G"]'),
      ('temur',         'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["U","R","G"]'),
      ('glint',         'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["U","B","R","G"]'),
      ('dune',          'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","B","R","G"]'),
      ('ink',           'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","U","R","G"]'),
      ('witch',         'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","U","B","G"]'),
      ('yore',          'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","U","B","R"]'),
      ('wubrg',         'Colors', 'COLOR_IDENTITY', 'EXACTLY', '["W","U","B","R","G"]'),
      ('colorless',     'Colors', 'COLOR_IDENTITY', 'IS_COLORLESS', NULL),
      ('monochromatic', 'Colors', 'COLOR_COUNT', 'EQ', '1'),
      ('two-colors',    'Colors', 'COLOR_COUNT', 'EQ', '2'),
      ('three-colors',  'Colors', 'COLOR_COUNT', 'EQ', '3'),
      ('four-colors',   'Colors', 'COLOR_COUNT', 'EQ', '4'),

      ('partners-in-crime',  'Deck building', 'HAS_PARTNER_COMMANDERS', 'EQ', 'true'),
      ('good-company',      'Deck building', 'HAS_COMPANION', 'EQ', 'true'),
      ('builded-character', 'Deck building', 'HAS_BACKGROUND', 'EQ', 'true')
    ) AS rules(code, category, fact, comparison, value)
    ORDER BY code
  LOOP
    SELECT * INTO achievement
    FROM app.achievements AS catalog
    WHERE catalog.code = target.code
      AND lower(catalog.category) = lower(target.category)
      AND catalog.archived_at IS NULL
    FOR UPDATE;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Expected active achievement % in category %.', target.code, target.category;
    END IF;

    SELECT count(*) = 1 AND bool_and(
      rule.recipient = 'WINNER'
      AND rule.fact_key::text = target.fact
      AND rule.operator::text = target.comparison
      AND rule.condition_value IS NOT DISTINCT FROM target.expected_value
    ) INTO rule_matches
    FROM api.achievement_game_fact_rules AS rule
    WHERE rule.achievement_id = achievement.id;

    IF rule_matches THEN
      CONTINUE;
    END IF;

    SELECT id INTO updated_id
    FROM private.update_achievement_with_rules(
      actor_id, achievement.id, achievement.code, achievement.name,
      achievement.description, achievement.category, achievement.display_order,
      achievement.archived_at, achievement.version,
      jsonb_build_array(jsonb_build_object(
        'recipient', 'WINNER',
        'conditions', jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
          'fact', target.fact,
          'operator', target.comparison,
          'value', target.expected_value
        )))
      ))
    );

    IF updated_id IS NULL THEN
      RAISE EXCEPTION 'Could not update achievement %.', target.code;
    END IF;
  END LOOP;
END
$configure_achievements$;

-- Read-only check. Expect 9 CMC, 36 Colors, and 3 Deck building configured.
SELECT
  achievement.category,
  count(DISTINCT achievement.id) AS active_achievements,
  count(DISTINCT rule.achievement_id) AS configured_achievements
FROM app.achievements AS achievement
LEFT JOIN api.achievement_game_fact_rules AS rule
  ON rule.achievement_id = achievement.id
WHERE achievement.archived_at IS NULL
  AND lower(achievement.category) IN ('cmc', 'colors', 'deck building')
GROUP BY achievement.category
ORDER BY achievement.category;
