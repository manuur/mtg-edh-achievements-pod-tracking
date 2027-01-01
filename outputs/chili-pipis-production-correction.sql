-- Correct the committed 17-game Chili Pipis import using the 37-game preview/develop export.
-- Run this entire file as the database owner in the Production Neon SQL Editor.
-- Leave the last line as ROLLBACK for the dry run. Change only that line to COMMIT to save.

BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL TIME ZONE 'UTC';
CREATE TEMP TABLE chili_pipis_correction_report (report jsonb) ON COMMIT DROP;

-- Apply a preview change only when Production still has the old value or the new value.
CREATE FUNCTION pg_temp.chili_apply_change(change jsonb, current_row jsonb, record_name text)
RETURNS jsonb LANGUAGE plpgsql AS $merge_fields$
DECLARE
  field text;
  new_value jsonb;
BEGIN
  IF current_row IS NULL THEN
    RAISE EXCEPTION 'Expected imported row missing: %', record_name;
  END IF;
  FOR field, new_value IN SELECT key, value FROM jsonb_each(change->'after') LOOP
    IF current_row->field IS DISTINCT FROM change->'before'->field
      AND current_row->field IS DISTINCT FROM new_value THEN
      RAISE EXCEPTION 'Production also changed %.% after the first import.', record_name, field;
    END IF;
    current_row := jsonb_set(current_row, ARRAY[field], new_value);
  END LOOP;
  RETURN current_row;
END;
$merge_fields$;

DO $correct_chili_pipis$
DECLARE
  delta jsonb := $chili_pipis_delta$
{
  "old_branch": "br-autumn-bread-av8y5ws0",
  "source_branch": "br-withered-cell-avox9vtx",
  "pod_id": "608865a0-80dc-4e5a-a4d6-49514bcba044",
  "owner_player_id": "66637425-417c-460d-bd81-c3477b266c83",
  "production_auth_user_id": "758f18bd-0110-4f74-90ac-25909e459c2e",
  "owner_email_sha256": "c8672fae2bd96cd09f514d4d8a93f455dc2c67084de56016c1e19159cb03795b",
  "retired_game": {"id":"33e958f4-e514-48e5-b00d-69e40f8f7db1","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"MONARCHY","played_at":"2026-08-30T22:04:00+00:00","created_at":"2026-08-30T22:07:21.309133+00:00","updated_at":"2026-08-30T22:07:21.309133+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"eb98f665-5164-421e-a55f-8dd73f4a8fdc","winner_player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":"SURVIVING_BANDITS","updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
  "retired_deck": {"id":"d96d13bf-c106-4763-b84c-164edff46706","name":"test","bracket":3,"version":1,"created_at":"2026-08-30T22:04:54.836506+00:00","updated_at":"2026-08-30T22:04:54.836506+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"797e224f-deda-4ba4-b770-c071b4ecb675","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
  "retired_membership": {"role":"GUEST","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","status":"ACTIVE","version":2,"player_id":"797e224f-deda-4ba4-b770-c071b4ecb675","created_at":"2026-08-30T22:04:19.903088+00:00","updated_at":"2026-12-15T17:52:56.077+00:00","archived_at":null,"membership_type":"INVITED"},
  "retired_player": {"id":"797e224f-deda-4ba4-b770-c071b4ecb675","version":1,"created_at":"2026-08-30T22:04:19.903088+00:00","updated_at":"2026-08-30T22:04:19.903088+00:00","archived_at":null,"auth_user_id":null,"display_name":"Lucho","theme_preference":"SYSTEM"},
  "retired_participants": [
    {"deck_id":"194ebf2c-4a4f-4704-bfa1-24f701327e03","game_id":"33e958f4-e514-48e5-b00d-69e40f8f7db1","is_winner":false,"mode_role":"BANDIT","player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-08-30T22:07:21.309133+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Dragon Hoard","power_level_snapshot":7.16,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"d96d13bf-c106-4763-b84c-164edff46706","game_id":"33e958f4-e514-48e5-b00d-69e40f8f7db1","is_winner":false,"mode_role":"TRAITOR","player_id":"797e224f-deda-4ba4-b770-c071b4ecb675","created_at":"2026-08-30T22:07:21.309133+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"test","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"6751166d-cb63-4dc2-b02f-82f030198479","game_id":"33e958f4-e514-48e5-b00d-69e40f8f7db1","is_winner":true,"mode_role":"KINGSGUARD","player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-08-30T22:07:21.309133+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Anti-Venom","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"a4744aa8-95b4-491a-a6e0-50025458e6bd","game_id":"33e958f4-e514-48e5-b00d-69e40f8f7db1","is_winner":false,"mode_role":"BANDIT","player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-08-30T22:07:21.309133+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Markov","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"666407b8-3740-427c-b5ad-a2f7539a5913","game_id":"33e958f4-e514-48e5-b00d-69e40f8f7db1","is_winner":true,"mode_role":"KING","player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-08-30T22:07:21.309133+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Aurna","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"46ba69d8-8b65-4d39-a9db-4e6abcb8c47b","game_id":"33e958f4-e514-48e5-b00d-69e40f8f7db1","is_winner":false,"mode_role":"BANDIT","player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-08-30T22:07:21.309133+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Aguja dinamica","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false}
  ],
  "pod_change": {"id":"608865a0-80dc-4e5a-a4d6-49514bcba044","key":"608865a0-80dc-4e5a-a4d6-49514bcba044","before":{"monarchy_bandit_rule_default":"SURVIVING_BANDITS"},"after":{"monarchy_bandit_rule_default":"ALL_BANDITS"}},
  "player_changes": [
    {"id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","key":"a3cf9612-540a-4e2c-86e9-afc38314e37f","before":{"display_name":"Mati","theme_preference":"SYSTEM"},"after":{"display_name":"Matias martinez","theme_preference":"DARK"}}
  ],
  "deck_changes": [
    {"id":"194ebf2c-4a4f-4704-bfa1-24f701327e03","key":"194ebf2c-4a4f-4704-bfa1-24f701327e03","before":{"power_level":6.9,"commander_cmc":9,"color_identity":["W","U","B","R","G"]},"after":{"power_level":7.16,"commander_cmc":null,"color_identity":null}}
  ],
  "shared_achievement_ids": [
    {"id":"b4bd104d-0988-4fe5-ac1b-fe6873473f3d","code":"jack-of-all-trades"},
    {"id":"a3ad43bc-2b3d-44c3-973d-f68a1be75d7e","code":"baby-steps"},
    {"id":"0f96ccf1-72bf-4170-a81e-e568091ee37b","code":"almost-a-kid"},
    {"id":"ce319c0e-2654-4e0f-a874-25ac870bc6bd","code":"kiddo"},
    {"id":"d2cb6078-7c7a-475e-bd8d-df4b32e12a05","code":"kinda-grown"},
    {"id":"b75e1ac7-89b2-4761-99fd-b84d5fd04d9c","code":"adult"},
    {"id":"54d0ac4e-9e6d-4d12-999c-61333408a670","code":"getting-big"},
    {"id":"82aa3efa-d6b1-4d19-ab76-fcfba0ae5786","code":"bigger-now"},
    {"id":"e233b5da-b29d-48a0-980a-e934b4bb4b83","code":"big-boys"},
    {"id":"8233b137-5d65-4af2-a866-d60a42c1b0df","code":"emrakul-much"},
    {"id":"4a74b582-d14c-4ecc-9816-be29113dd9bf","code":"monowhite"},
    {"id":"e80159b3-83cc-4109-a176-d660e1ea5b51","code":"monoblue"},
    {"id":"52530dbf-4616-4c68-9442-10787a5f4927","code":"monoblack"},
    {"id":"42df551f-eedb-4496-aef5-5b5937e16a15","code":"monored"},
    {"id":"cbf492cd-cb9d-42c4-9899-a95d87d9634b","code":"monogreen"},
    {"id":"120d705e-ef6d-4111-a34e-b1337c24aec1","code":"azorius"},
    {"id":"2562722c-e6db-43f6-a649-7838eb3b225e","code":"boros"},
    {"id":"13cff8bb-cf6d-4ed9-9496-c45ec0d9ac96","code":"dimir"},
    {"id":"eea015ec-955a-4419-976c-3a4f0c0eed36","code":"golgari"},
    {"id":"7459a124-499b-487a-aae2-72ee9dea63fd","code":"gruul"},
    {"id":"43b1a85b-1869-4cbd-8da7-1ab7ab0f47f9","code":"izzet"},
    {"id":"1417479b-3ec8-469d-b1d2-9af7858d477f","code":"orzhov"},
    {"id":"c59b9336-16cf-41e8-b249-eab503f1cd06","code":"rakdos"},
    {"id":"c1cc6259-9599-4f37-9e95-0b2aa984f210","code":"selesnya"},
    {"id":"85bee102-c709-4cc2-8874-ead9e303adcb","code":"simic"},
    {"id":"0f16ccd3-53ba-4c54-85e3-484a9d55929b","code":"abzan"},
    {"id":"9239e260-67d2-4bbd-a220-2b3171640a35","code":"bant"},
    {"id":"1de5eace-5e7b-4659-8ade-f723a8c4306d","code":"esper"},
    {"id":"f233eaf7-c38d-4947-98c2-0bcc63ee0a88","code":"grixis"},
    {"id":"b12d840b-c224-4656-bc65-509caab5f104","code":"jeskai"},
    {"id":"1bdd84a6-70b6-4eb6-9586-2f981f4e1d65","code":"jund"},
    {"id":"00f2cd76-0254-4a2f-895f-0e37d60447ae","code":"mardu"},
    {"id":"54226af1-5f74-433a-9c16-6be912d7c0e6","code":"naya"},
    {"id":"2360db6f-d485-4cc5-91e5-8e156a34edba","code":"sultai"},
    {"id":"a6d3757a-d6f2-4dcb-a060-94b6e436707a","code":"temur"},
    {"id":"6007f1bb-b5af-4e7d-880e-9659d3233aab","code":"glint"},
    {"id":"eea345c3-e76f-4706-b03c-113adc9acf9d","code":"dune"},
    {"id":"89296e54-bf4e-422f-8464-08a210dd4a18","code":"ink"},
    {"id":"2cbf306c-105d-4182-a8dc-31acafac3dd3","code":"witch"},
    {"id":"914584b8-137c-419f-bd2e-89ce9f7ca51f","code":"yore"},
    {"id":"14567584-9303-4600-9c99-2cb488597005","code":"wubrg"},
    {"id":"437dceab-5cb7-41b7-891c-1462daebe438","code":"colorless"},
    {"id":"b211840a-2a51-418d-88e9-d799cf930f7c","code":"monochromatic"},
    {"id":"c2c1dd04-9d0a-41cb-a93d-f6179ecc4eca","code":"two-colors"},
    {"id":"17ce8ccc-5fdb-4e06-9ba2-56bf15089479","code":"three-colors"},
    {"id":"f106ed9c-699d-4363-8a1b-8bbeaa550100","code":"four-colors"},
    {"id":"947ed7fb-967b-4eca-8cab-732d20dd8ea8","code":"headshot"},
    {"id":"0d9bbeb9-1802-4957-8654-31eadb9c9804","code":"double-tap"},
    {"id":"e90acb24-7dc1-4f1a-b69d-d74900a4de1e","code":"you-are-reaching-now"},
    {"id":"b8e0ff28-d742-4d82-904b-943e9ae59f65","code":"partners-in-crime"},
    {"id":"02a2b9a9-1ae2-4c19-96a1-b3ca3951d902","code":"good-company"},
    {"id":"9ad170a4-9155-40c6-8f2a-c246b79cd7ac","code":"builded-character"},
    {"id":"16c83b57-db9f-4280-bc02-143ab68f4217","code":"oh-shit"},
    {"id":"af99422c-249c-491d-b612-315418cdc1b2","code":"holy-shit"},
    {"id":"003d8a92-5bcc-4b51-adfe-84f95519fd91","code":"that-was-close"},
    {"id":"8ce35418-c458-4320-8675-c29e7bdd7204","code":"rise-from-the-ashes"},
    {"id":"cf180a93-b2ed-47f6-90c5-34174f9118dd","code":"commander-game"},
    {"id":"e7037f66-c37f-4bf8-9731-73186c7ba431","code":"big-pod"},
    {"id":"9b4c6d84-4563-4223-8dc0-3502ad243211","code":"getting-outta-hand"},
    {"id":"e05134a3-4930-482c-a2e9-afa780646088","code":"pentagon"},
    {"id":"be6077f6-eded-402f-9576-24a4fe637dbe","code":"asterisk"},
    {"id":"529a8da9-a989-4218-a941-63b14c9d5001","code":"archenemy"},
    {"id":"01dbcfdc-ab39-4993-a706-6806c30b06d9","code":"heroes-of-old"},
    {"id":"cf45e797-39bc-4320-b83b-359413519184","code":"monarchy"},
    {"id":"2529a6a1-93bc-4d41-99ca-283b9d6594c4","code":"monarchy-kingsguard"},
    {"id":"8b7081fd-2822-445c-9729-57c2a66ec673","code":"monarchy-traitor"},
    {"id":"0fdb5e78-4a30-4d26-93d9-12520233bff6","code":"monarchy-bandit"},
    {"id":"447d1c81-0cd1-41dc-aa2f-0bcfc3eec635","code":"comander-power"},
    {"id":"8adbd5c9-e51b-4ccb-91be-d529c93be3e9","code":"oops-no-more-cards"},
    {"id":"e9815aa2-ae5e-4064-a88c-42e286644f5e","code":"you-disgust-me"},
    {"id":"0c067929-26a3-4848-947f-61680184ef45","code":"tribal"},
    {"id":"046f1fa8-f079-43e8-9443-7843f619940a","code":"voltron"},
    {"id":"53b595e1-c752-45e9-baa5-6446d2874cec","code":"aura-1000"},
    {"id":"0bd8923f-c505-4603-b86f-be3b7d65023f","code":"darkest-ritual"},
    {"id":"52d32f1e-d30b-4b2a-9421-f029b78a6a16","code":"necromancer"},
    {"id":"15a06e25-499b-4ebb-b747-78db082c173f","code":"thicc-boi"},
    {"id":"19d14f10-1b2f-448c-b920-daf806711b5b","code":"haha-nice"},
    {"id":"6f45125e-5860-4ca8-bbf8-3217c470b514","code":"six-seven"},
    {"id":"965dce68-74b8-42a6-bbee-b95fdc02b858","code":"the-number-of-the-beast"},
    {"id":"a3609f03-e8ae-41ad-84eb-e203cfb2ed69","code":"cardboard-win"},
    {"id":"828fc988-a252-443f-b485-7bc97719046b","code":"one-man-army"},
    {"id":"a787bd04-e860-4f39-898c-b23286a16f1e","code":"wombo-combo"},
    {"id":"c53935d3-4693-440e-9e1d-87d88996ecc9","code":"sidequest"}
  ],
  "category_changes": [
    {"id":"785f614b-26d1-46d0-ab31-8f2b7d2e2537","key":"cmc","before":{"display_order":10},"after":{"display_order":20}},
    {"id":"a1737160-893a-4b57-8cf5-9afc7bebe053","key":"colors","before":{"display_order":20},"after":{"display_order":30}},
    {"id":"882ecdd6-fb17-45b6-9894-54c10dff352a","key":"deck building","before":{"display_order":30},"after":{"display_order":40}},
    {"id":"af77321c-174b-4109-be14-46ac8a8997c7","key":"damage","before":{"display_order":40},"after":{"display_order":60}},
    {"id":"c0e1d3a2-33e2-43f9-8fbc-f555698a700a","key":"life","before":{"display_order":50},"after":{"display_order":90}},
    {"id":"b9ca3231-42de-41c1-b1ca-e830effa46fa","key":"player removal","before":{"display_order":60},"after":{"display_order":50}},
    {"id":"6c183882-a518-4f23-9d60-44d57c7b30af","key":"power level","before":{"display_order":80},"after":{"display_order":100}},
    {"id":"7f1194f9-98c2-48dd-9d1e-261d1b0f00b9","key":"wincon","before":{"display_order":90},"after":{"display_order":110}},
    {"id":"2b56692a-38c7-4ad4-9caa-82b4a7ff86f7","key":"against the horde","before":{"display_order":100},"after":{"display_order":10}},
    {"id":"cd4f168b-a35b-463c-8c1b-0d37c0c4ff54","key":"modes","before":{"display_order":110},"after":{"display_order":80}}
  ],
  "achievement_changes": [
    {"id":"b4bd104d-0988-4fe5-ac1b-fe6873473f3d","key":"jack-of-all-trades","before":{"archived_at":"2026-08-26T23:43:07.359+00:00","description":"Ganarle a los 7 mazos de la Horda, con un mismo mazo","display_order":1},"after":{"archived_at":"2026-08-29T11:14:18.393+00:00","description":"","display_order":0}},
    {"id":"947ed7fb-967b-4eca-8cab-732d20dd8ea8","key":"headshot","before":{"display_order":47},"after":{"display_order":60}},
    {"id":"0d9bbeb9-1802-4957-8654-31eadb9c9804","key":"double-tap","before":{"description":"Hacer 50 de daño a un player en un turno","display_order":48},"after":{"description":"Hacer 80 de daño a un player en un turno","display_order":61}},
    {"id":"e90acb24-7dc1-4f1a-b69d-d74900a4de1e","key":"you-are-reaching-now","before":{"description":"Hacer 100 de daño a un player en un turno","display_order":49},"after":{"description":"Hacer 120 de daño a un player en un turno","display_order":62}},
    {"id":"16c83b57-db9f-4280-bc02-143ab68f4217","key":"oh-shit","before":{"display_order":53},"after":{"display_order":70}},
    {"id":"af99422c-249c-491d-b612-315418cdc1b2","key":"holy-shit","before":{"display_order":54},"after":{"display_order":71}},
    {"id":"003d8a92-5bcc-4b51-adfe-84f95519fd91","key":"that-was-close","before":{"display_order":55},"after":{"display_order":75}},
    {"id":"8ce35418-c458-4320-8675-c29e7bdd7204","key":"rise-from-the-ashes","before":{"display_order":56},"after":{"display_order":76}},
    {"id":"9b4c6d84-4563-4223-8dc0-3502ad243211","key":"getting-outta-hand","before":{"description":"Ganar una partida de 6 o mas jugadores, todos contra todos"},"after":{"description":"Ganar una partida de 6 jugadores o más, todos contra todos"}},
    {"id":"529a8da9-a989-4218-a941-63b14c9d5001","key":"archenemy","before":{"display_order":60},"after":{"display_order":100}},
    {"id":"01dbcfdc-ab39-4993-a706-6806c30b06d9","key":"heroes-of-old","before":{"display_order":70},"after":{"display_order":110}},
    {"id":"cf45e797-39bc-4320-b83b-359413519184","key":"monarchy","before":{"display_order":80},"after":{"display_order":60}},
    {"id":"2529a6a1-93bc-4d41-99ca-283b9d6594c4","key":"monarchy-kingsguard","before":{"display_order":90},"after":{"display_order":70}},
    {"id":"8b7081fd-2822-445c-9729-57c2a66ec673","key":"monarchy-traitor","before":{"display_order":100},"after":{"display_order":80}},
    {"id":"0fdb5e78-4a30-4d26-93d9-12520233bff6","key":"monarchy-bandit","before":{"display_order":110},"after":{"display_order":90}},
    {"id":"447d1c81-0cd1-41dc-aa2f-0bcfc3eec635","key":"comander-power","before":{"display_order":10},"after":{"display_order":59}},
    {"id":"8adbd5c9-e51b-4ccb-91be-d529c93be3e9","key":"oops-no-more-cards","before":{"display_order":20},"after":{"display_order":57}},
    {"id":"e9815aa2-ae5e-4064-a88c-42e286644f5e","key":"you-disgust-me","before":{"display_order":30},"after":{"display_order":58}}
  ],
  "retired_fact_rules": [
    {"parent":{"id":"a281e7e6-8ff8-4187-9e72-439beca7f949","version":1,"rule_type":"GAME_FACT","created_at":"2026-12-15T16:29:13.718135+00:00","updated_at":"2026-12-15T16:29:13.718135+00:00","archived_at":null,"achievement_id":"01dbcfdc-ab39-4993-a706-6806c30b06d9","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},"detail":{"rule_id":"a281e7e6-8ff8-4187-9e72-439beca7f949","recipient":"WINNER","display_order":0},"conditions":[{"id":"cd904dfd-33fa-4ee4-8eed-0ea24c6bc2c1","rule_id":"a281e7e6-8ff8-4187-9e72-439beca7f949","fact_key":"GAME_MODE","operator":"EQ","display_order":0,"condition_value":"ARCHENEMY"},{"id":"c41f9d38-d668-4108-9879-96d38e5a7ba0","rule_id":"a281e7e6-8ff8-4187-9e72-439beca7f949","fact_key":"WINNER_ROLE","operator":"EQ","display_order":1,"condition_value":"HERO"}]},
    {"parent":{"id":"bf7009a4-3019-47ec-8283-3d44b10bbc6f","version":1,"rule_type":"GAME_FACT","created_at":"2026-12-15T16:28:53.343076+00:00","updated_at":"2026-12-15T16:28:53.343076+00:00","archived_at":null,"achievement_id":"529a8da9-a989-4218-a941-63b14c9d5001","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},"detail":{"rule_id":"bf7009a4-3019-47ec-8283-3d44b10bbc6f","recipient":"WINNER","display_order":0},"conditions":[{"id":"6d08ea0b-ea1a-4920-b386-4e2d70982a9a","rule_id":"bf7009a4-3019-47ec-8283-3d44b10bbc6f","fact_key":"GAME_MODE","operator":"EQ","display_order":0,"condition_value":"ARCHENEMY"},{"id":"c9df125d-9fa1-4d0d-9c91-608633070df6","rule_id":"bf7009a4-3019-47ec-8283-3d44b10bbc6f","fact_key":"WINNER_ROLE","operator":"EQ","display_order":1,"condition_value":"ARCHENEMY"}]},
    {"parent":{"id":"e2d01b33-14ab-4a8a-b3cc-21ffd6ccc345","version":1,"rule_type":"GAME_FACT","created_at":"2026-12-17T17:07:05.978566+00:00","updated_at":"2026-12-17T17:07:05.978566+00:00","archived_at":null,"achievement_id":"e233b5da-b29d-48a0-980a-e934b4bb4b83","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},"detail":{"rule_id":"e2d01b33-14ab-4a8a-b3cc-21ffd6ccc345","recipient":"WINNER","display_order":0},"conditions":[{"id":"3ba9e2c3-6927-434a-9054-3ce4cb562841","rule_id":"e2d01b33-14ab-4a8a-b3cc-21ffd6ccc345","fact_key":"COMMANDER_CMC","operator":"EQ","display_order":0,"condition_value":9}]}
  ],
  "new_players": [
    {"id":"0274335e-c251-4a9f-90a7-6450c99aa285","version":1,"created_at":"2026-08-29T16:38:58.673457+00:00","updated_at":"2026-08-29T16:38:58.673457+00:00","archived_at":null,"auth_user_id":null,"display_name":"Lucho","theme_preference":"SYSTEM"},
    {"id":"fbcb6372-899b-434c-b5f9-8adc587fa36d","version":1,"created_at":"2026-12-10T00:19:27.581039+00:00","updated_at":"2026-12-10T00:19:27.581039+00:00","archived_at":null,"auth_user_id":null,"display_name":"Osqui","theme_preference":"SYSTEM"}
  ],
  "new_memberships": [
    {"role":"GUEST","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","status":"ACTIVE","version":1,"player_id":"0274335e-c251-4a9f-90a7-6450c99aa285","created_at":"2026-08-29T16:38:58.673457+00:00","updated_at":"2026-08-29T16:38:58.673457+00:00","archived_at":null,"membership_type":"REGULAR"},
    {"role":"GUEST","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","status":"ACTIVE","version":1,"player_id":"fbcb6372-899b-434c-b5f9-8adc587fa36d","created_at":"2026-12-10T00:19:27.581039+00:00","updated_at":"2026-12-10T00:19:27.581039+00:00","archived_at":null,"membership_type":"REGULAR"}
  ],
  "new_decks": [
    {"id":"026be352-2b33-499a-b523-f10d995fc024","name":"Y'shtola","bracket":3,"version":1,"created_at":"2026-08-29T21:06:32.337291+00:00","updated_at":"2026-08-29T21:06:32.337291+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"0274335e-c251-4a9f-90a7-6450c99aa285","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"0bfe1008-a924-4c16-a0f6-e1a048dd246a","name":"Counter Annihilation","bracket":3,"version":1,"created_at":"2026-08-29T15:43:31.282875+00:00","updated_at":"2026-08-29T15:43:31.282875+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"1b200120-538b-4101-9ff1-50c71d40ddde","name":"KRAAAAAANG!","bracket":2,"version":1,"created_at":"2026-11-09T21:47:53.370276+00:00","updated_at":"2026-11-09T21:47:53.370276+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"262866fa-c3bd-433a-9b5a-497e2b9e129f","name":"Skeletor","bracket":3,"version":1,"created_at":"2026-10-31T03:54:10.876971+00:00","updated_at":"2026-10-31T03:54:10.876971+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"2690cef4-67f1-4c7a-826d-5be9d54b7fcd","name":"Nelly","bracket":3,"version":1,"created_at":"2026-08-29T16:39:32.773732+00:00","updated_at":"2026-08-29T16:39:32.773732+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"0274335e-c251-4a9f-90a7-6450c99aa285","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"2cada767-2ded-487a-82ff-c45b36cc31b8","name":"Radha's eternal fight","bracket":3,"version":1,"created_at":"2026-10-10T04:17:39.384232+00:00","updated_at":"2026-10-10T04:17:39.384232+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"66637425-417c-460d-bd81-c3477b266c83","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"313cd647-a866-4bb8-94bb-d311f6e81aa9","name":"The Ur-Sphinx","bracket":3,"version":1,"created_at":"2026-10-31T00:02:22.423368+00:00","updated_at":"2026-10-31T00:02:22.423368+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"35c2b75d-d0cb-4ee3-a134-151cf5f0d455","name":"Prosper Tome-Bound","bracket":3,"version":1,"created_at":"2026-12-10T03:58:42.737633+00:00","updated_at":"2026-12-10T03:58:42.737633+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"373278c1-4df4-4823-aa3d-e3e7a82470b3","name":"Squirrel chaos","bracket":3,"version":1,"created_at":"2026-11-15T00:30:14.829559+00:00","updated_at":"2026-11-15T00:30:14.829559+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"3a62f3a9-7e68-48c5-8af8-95080e47fe42","name":"Stardew Valley","bracket":3,"version":1,"created_at":"2026-08-29T01:23:46.508342+00:00","updated_at":"2026-08-29T01:23:46.508342+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"44b84d63-22da-4cc2-9e55-87e4b6f68ccd","name":"Miracle Man","bracket":2,"version":1,"created_at":"2026-11-09T21:47:34.874397+00:00","updated_at":"2026-11-09T21:47:34.874397+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"44b97e09-3088-406b-b7b7-c8ddd736433b","name":"The Void","bracket":2,"version":1,"created_at":"2026-11-09T21:47:09.555812+00:00","updated_at":"2026-11-09T21:47:09.555812+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"66637425-417c-460d-bd81-c3477b266c83","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"46b92e55-3268-4671-8c39-c718b7d69962","name":"Bant Estrid","bracket":3,"version":1,"created_at":"2026-12-10T00:32:09.297556+00:00","updated_at":"2026-12-10T00:32:09.297556+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"fbcb6372-899b-434c-b5f9-8adc587fa36d","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"59e94f07-409f-4309-98ac-80f9e2e450f2","name":"Orko","bracket":3,"version":1,"created_at":"2026-10-31T00:02:01.327872+00:00","updated_at":"2026-10-31T00:02:01.327872+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"5ea50a9e-96b2-43c6-980d-be1be6058cf5","name":"Praetorian","bracket":3,"version":3,"created_at":"2026-08-29T21:07:37.689863+00:00","updated_at":"2026-08-30T16:59:30.45+00:00","archived_at":null,"power_level":7.24,"moxfield_url":"https://moxfield.com/decks/RsjIPZTpYEy6IzFAIoboLA","commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"6644e446-4dbe-4405-bc4a-28898f6f5d97","name":"Smaug","bracket":3,"version":1,"created_at":"2026-09-26T02:50:44.194071+00:00","updated_at":"2026-09-26T02:50:44.194071+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"73383104-f3ed-4355-936f-6b628d458825","name":"Mandibulin","bracket":3,"version":1,"created_at":"2026-08-29T18:47:54.583346+00:00","updated_at":"2026-08-29T18:47:54.583346+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"7a1d649f-805c-4b72-b1ee-28aec11d6ce3","name":"SephiGOD","bracket":3,"version":2,"created_at":"2026-08-29T21:07:07.247892+00:00","updated_at":"2026-08-30T17:02:36.622+00:00","archived_at":null,"power_level":7.92,"moxfield_url":"https://moxfield.com/decks/__EMpIV-kUWw5GK88fTiXg","commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"7b185fb4-adb0-420e-9ea9-504e43557dc0","name":"Galadriel","bracket":3,"version":1,"created_at":"2026-08-29T05:51:40.553371+00:00","updated_at":"2026-08-29T05:51:40.553371+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"ab20340c-88c2-4d82-a929-7508d50cdbd7","name":"Lord of the Nazgûl","bracket":3,"version":1,"created_at":"2026-08-29T01:22:23.16369+00:00","updated_at":"2026-08-29T01:22:23.16369+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"b6739a97-4979-429c-9c13-6984f548a6cb","name":"XP","bracket":3,"version":1,"created_at":"2026-11-15T00:30:31.949684+00:00","updated_at":"2026-11-15T00:30:31.949684+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"be1d10c6-5df1-4b51-9f5e-0477a86883ef","name":"Yennett","bracket":3,"version":1,"created_at":"2026-10-09T23:01:51.814198+00:00","updated_at":"2026-10-09T23:01:51.814198+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"c825038c-0afc-4e99-91a7-4949d06dab31","name":"Everforger","bracket":2,"version":1,"created_at":"2026-11-09T21:47:22.01947+00:00","updated_at":"2026-11-09T21:47:22.01947+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"d297899d-a3c2-4058-8919-6d9e04d1d6bf","name":"Thorin y sus amigos","bracket":3,"version":1,"created_at":"2026-09-26T02:38:34.606767+00:00","updated_at":"2026-09-26T02:38:34.606767+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"dd0a6412-e4ec-4d73-adb6-3b5851ca70a4","name":"Evil-Lyn","bracket":3,"version":1,"created_at":"2026-11-15T00:29:58.994922+00:00","updated_at":"2026-11-15T00:29:58.994922+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"e642c5e9-8507-49e6-9c5c-9767c7d971cb","name":"War","bracket":3,"version":1,"created_at":"2026-09-26T02:38:06.962043+00:00","updated_at":"2026-09-26T02:38:06.962043+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"eac1f5a4-2130-42e4-bdd6-3732656a67cc","name":"Sultai Challenge","bracket":2,"version":1,"created_at":"2026-12-10T00:31:40.963476+00:00","updated_at":"2026-12-10T00:31:40.963476+00:00","archived_at":null,"power_level":5.11,"moxfield_url":"https://moxfield.com/decks/ItihAeJd53Kdp8i41q2ZAg","commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"66637425-417c-460d-bd81-c3477b266c83","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false},
    {"id":"f62a0c7e-9570-4eb9-ae30-cf3f63b05585","name":"Eddie","bracket":3,"version":1,"created_at":"2026-08-29T01:23:12.113134+00:00","updated_at":"2026-08-29T01:23:12.113134+00:00","archived_at":null,"power_level":null,"moxfield_url":null,"commander_cmc":null,"has_companion":false,"color_identity":null,"has_background":false,"owner_player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","has_partner_commanders":false}
  ],
  "new_games": [
    {"id":"74a87404-f683-45b0-83bc-ef40179a2fa2","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-08-29T02:45:00+00:00","created_at":"2026-08-29T02:45:15.914093+00:00","updated_at":"2026-08-29T02:45:15.914093+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"ae5df783-56ac-4c39-9ba9-64ba9091d26b","winner_player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"c5a37936-2659-4fba-8db5-69a05e931c74","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-08-29T05:51:00+00:00","created_at":"2026-08-29T05:52:07.404518+00:00","updated_at":"2026-08-29T05:52:07.404518+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"4640d79d-3d66-499a-b7c6-857c6e0c964a","winner_player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"f3f25645-74c8-40b1-9f36-33e4dd6a3481","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-08-29T15:42:00+00:00","created_at":"2026-08-29T15:43:45.572855+00:00","updated_at":"2026-08-29T15:43:45.572855+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"2994066d-2526-48cf-a358-72ab026949f5","winner_player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"1571e40f-4456-4662-9b27-43f3109e3531","notes":"Esta partida la ganaron Mecha y Mati en Asterisco","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-08-29T18:47:00+00:00","created_at":"2026-08-29T18:48:21.015546+00:00","updated_at":"2026-08-29T18:48:21.015546+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"8d02d366-ced2-4ccd-8dd1-2b5c2a1b8f4a","winner_player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"2eccd74c-daea-467a-853e-b2088a35f086","notes":"Mecha rey, mati guardia","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-08-29T21:47:00+00:00","created_at":"2026-08-29T21:47:58.869406+00:00","updated_at":"2026-08-29T21:47:58.869406+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"0fe667d4-c504-4e35-a4c6-f0726ed37985","winner_player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"e364024d-3b72-454d-b615-83d50801cb7c","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-09-26T01:30:00+00:00","created_at":"2026-09-26T02:51:25.737624+00:00","updated_at":"2026-09-26T02:51:25.737624+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"822f49b8-b14c-475a-8b3c-71f124f415a7","winner_player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"3ec8e659-a5cc-449c-bc16-38cbfae69226","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-09-26T03:14:00+00:00","created_at":"2026-09-26T03:14:48.454257+00:00","updated_at":"2026-09-26T03:14:48.454257+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"e457b532-1726-4720-93f0-60052e3422aa","winner_player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"1561b2bc-bf49-4ebf-8a3a-c01c8a4ba35b","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-09-26T06:29:00+00:00","created_at":"2026-09-26T06:30:05.567167+00:00","updated_at":"2026-09-26T06:30:05.567167+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"ef8fe961-891a-46d6-911a-e8e91bec9c5e","winner_player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"a1c1f1b3-733a-4f6f-9815-23de80435a74","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-10-09T23:00:00+00:00","created_at":"2026-10-09T23:02:03.691468+00:00","updated_at":"2026-10-09T23:02:03.691468+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"bc14bf88-96c1-44c0-856f-26d25f1da3eb","winner_player_id":"66637425-417c-460d-bd81-c3477b266c83","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"ec3e20cc-6fa7-4e5e-95c3-429f85662257","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-10-10T04:16:00+00:00","created_at":"2026-10-10T04:18:25.03573+00:00","updated_at":"2026-10-10T04:18:25.03573+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"9416c92a-434a-4554-b3cb-46bae05eac1d","winner_player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"df4ddf51-e5ea-41c2-888e-1efad892ce3a","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-10-31T00:01:00+00:00","created_at":"2026-10-31T00:02:34.227092+00:00","updated_at":"2026-10-31T00:02:34.227092+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"f2a6d778-2e98-4c97-b482-b546be255056","winner_player_id":"66637425-417c-460d-bd81-c3477b266c83","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"d896af42-e3f1-4d67-b976-ab2f85d18854","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-10-31T01:32:00+00:00","created_at":"2026-10-31T01:32:51.49907+00:00","updated_at":"2026-10-31T01:32:51.49907+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"d5dfa587-6024-4cc9-8fea-61764f231298","winner_player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"129eef83-048e-4bb2-a601-209a7ce70c9a","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-10-31T03:53:00+00:00","created_at":"2026-10-31T03:54:19.502365+00:00","updated_at":"2026-10-31T03:54:19.502365+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"345fc529-d8be-41ce-932f-79f8cdf0095e","winner_player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"fa4f533e-12af-41f0-a9c3-49d241c7e1b9","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-10-31T05:10:00+00:00","created_at":"2026-10-31T05:11:12.344206+00:00","updated_at":"2026-10-31T05:11:12.344206+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"04851fdd-5854-4a88-94f5-19b2516373e5","winner_player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"f4206c4e-a493-4830-8868-8e40e1e22ebd","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-11-09T21:45:00+00:00","created_at":"2026-11-09T21:48:01.661445+00:00","updated_at":"2026-11-09T21:48:01.661445+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"5135afd6-1d6b-493f-92bd-776363e88539","winner_player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"1a5ec7f1-831d-4e75-9723-c02377670b15","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-11-15T00:28:00+00:00","created_at":"2026-11-15T00:30:41.680776+00:00","updated_at":"2026-11-15T00:30:41.680776+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"967a1f4c-16c3-486a-bb19-620bbaed264f","winner_player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"5216c1e0-6379-4d5e-80f6-71fa803968a5","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-11-15T05:40:00+00:00","created_at":"2026-11-15T05:41:41.565171+00:00","updated_at":"2026-11-15T05:41:41.565171+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"9c9510af-91cc-4a6c-866a-d585f2a9c83a","winner_player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"85926a19-bb73-4d17-852d-fb834066f238","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-11-15T07:03:00+00:00","created_at":"2026-11-15T07:03:58.710905+00:00","updated_at":"2026-11-15T07:03:58.710905+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"4ce64ecf-6723-40e9-a376-4a83791060ac","winner_player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"f2b5fcf2-4233-4371-ad5e-7391eabec8c4","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-12-10T00:19:00+00:00","created_at":"2026-12-10T00:32:17.508049+00:00","updated_at":"2026-12-10T00:32:17.508049+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"d30d207e-837e-45c5-9b99-2702ead1f361","winner_player_id":"66637425-417c-460d-bd81-c3477b266c83","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"f4749dd9-8511-4d69-b95a-6188d90a9905","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":2,"game_mode":"FREE_FOR_ALL","played_at":"2026-12-10T03:57:00+00:00","created_at":"2026-12-10T03:58:55.233028+00:00","updated_at":"2026-12-10T04:00:08.268211+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"16df9879-1546-4b2c-bc6f-af66e844f32a","winner_player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"bd26d50a-afb3-4915-8faf-3826fbeef52a","notes":"","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","version":1,"game_mode":"FREE_FOR_ALL","played_at":"2026-12-10T04:52:00+00:00","created_at":"2026-12-10T04:56:17.1742+00:00","updated_at":"2026-12-10T04:56:17.1742+00:00","archived_at":null,"result_kind":"WIN","idempotency_key":"90322d20-5a8d-4fae-b5a1-4289fe2f6827","winner_player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","monarchy_bandit_rule":null,"updated_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"}
  ],
  "new_participants": [
    {"deck_id":"111d488a-8d34-49e3-9f91-0011604bb246","game_id":"129eef83-048e-4bb2-a601-209a7ce70c9a","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-10-31T03:54:19.502365+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"ProliferElf","power_level_snapshot":6.42,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"313cd647-a866-4bb8-94bb-d311f6e81aa9","game_id":"129eef83-048e-4bb2-a601-209a7ce70c9a","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-10-31T03:54:19.502365+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"The Ur-Sphinx","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"a4744aa8-95b4-491a-a6e0-50025458e6bd","game_id":"129eef83-048e-4bb2-a601-209a7ce70c9a","is_winner":true,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-10-31T03:54:19.502365+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Markov","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"262866fa-c3bd-433a-9b5a-497e2b9e129f","game_id":"129eef83-048e-4bb2-a601-209a7ce70c9a","is_winner":false,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-10-31T03:54:19.502365+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Skeletor","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"194ebf2c-4a4f-4704-bfa1-24f701327e03","game_id":"1561b2bc-bf49-4ebf-8a3a-c01c8a4ba35b","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-09-26T06:30:05.567167+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Dragon Hoard","power_level_snapshot":7.16,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"e1519b6f-a5a8-4738-aff6-d1fdd6cc6fa7","game_id":"1561b2bc-bf49-4ebf-8a3a-c01c8a4ba35b","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-09-26T06:30:05.567167+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Radaflash","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"7b185fb4-adb0-420e-9ea9-504e43557dc0","game_id":"1561b2bc-bf49-4ebf-8a3a-c01c8a4ba35b","is_winner":false,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-09-26T06:30:05.567167+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Galadriel","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"e642c5e9-8507-49e6-9c5c-9767c7d971cb","game_id":"1561b2bc-bf49-4ebf-8a3a-c01c8a4ba35b","is_winner":true,"mode_role":null,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-09-26T06:30:05.567167+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"War","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"6644e446-4dbe-4405-bc4a-28898f6f5d97","game_id":"1561b2bc-bf49-4ebf-8a3a-c01c8a4ba35b","is_winner":false,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-09-26T06:30:05.567167+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Smaug","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"2690cef4-67f1-4c7a-826d-5be9d54b7fcd","game_id":"1571e40f-4456-4662-9b27-43f3109e3531","is_winner":false,"mode_role":null,"player_id":"0274335e-c251-4a9f-90a7-6450c99aa285","created_at":"2026-08-29T18:48:21.015546+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Nelly","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"194ebf2c-4a4f-4704-bfa1-24f701327e03","game_id":"1571e40f-4456-4662-9b27-43f3109e3531","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-08-29T18:48:21.015546+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Dragon Hoard","power_level_snapshot":7.16,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"86b2414d-7c0a-47cb-bf95-36fb4300054e","game_id":"1571e40f-4456-4662-9b27-43f3109e3531","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-08-29T18:48:21.015546+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Bardopolis","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"552a3183-6468-47ab-9398-e9fdd52e2a82","game_id":"1571e40f-4456-4662-9b27-43f3109e3531","is_winner":false,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-08-29T18:48:21.015546+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Tidus","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"0bfe1008-a924-4c16-a0f6-e1a048dd246a","game_id":"1571e40f-4456-4662-9b27-43f3109e3531","is_winner":true,"mode_role":null,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-08-29T18:48:21.015546+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Counter Annihilation","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"73383104-f3ed-4355-936f-6b628d458825","game_id":"1571e40f-4456-4662-9b27-43f3109e3531","is_winner":false,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-08-29T18:48:21.015546+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Mandibulin","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"111d488a-8d34-49e3-9f91-0011604bb246","game_id":"1a5ec7f1-831d-4e75-9723-c02377670b15","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-11-15T00:30:41.680776+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"ProliferElf","power_level_snapshot":6.42,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"373278c1-4df4-4823-aa3d-e3e7a82470b3","game_id":"1a5ec7f1-831d-4e75-9723-c02377670b15","is_winner":true,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-11-15T00:30:41.680776+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Squirrel chaos","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"b6739a97-4979-429c-9c13-6984f548a6cb","game_id":"1a5ec7f1-831d-4e75-9723-c02377670b15","is_winner":false,"mode_role":null,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-11-15T00:30:41.680776+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"XP","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"dd0a6412-e4ec-4d73-adb6-3b5851ca70a4","game_id":"1a5ec7f1-831d-4e75-9723-c02377670b15","is_winner":false,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-11-15T00:30:41.680776+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Evil-Lyn","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"026be352-2b33-499a-b523-f10d995fc024","game_id":"2eccd74c-daea-467a-853e-b2088a35f086","is_winner":false,"mode_role":null,"player_id":"0274335e-c251-4a9f-90a7-6450c99aa285","created_at":"2026-08-29T21:47:58.869406+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Y'shtola","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"194ebf2c-4a4f-4704-bfa1-24f701327e03","game_id":"2eccd74c-daea-467a-853e-b2088a35f086","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-08-29T21:47:58.869406+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Dragon Hoard","power_level_snapshot":7.16,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"7a1d649f-805c-4b72-b1ee-28aec11d6ce3","game_id":"2eccd74c-daea-467a-853e-b2088a35f086","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-08-29T21:47:58.869406+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"SephiGOD","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"552a3183-6468-47ab-9398-e9fdd52e2a82","game_id":"2eccd74c-daea-467a-853e-b2088a35f086","is_winner":false,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-08-29T21:47:58.869406+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Tidus","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"5ea50a9e-96b2-43c6-980d-be1be6058cf5","game_id":"2eccd74c-daea-467a-853e-b2088a35f086","is_winner":true,"mode_role":null,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-08-29T21:47:58.869406+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Praetorian","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"73383104-f3ed-4355-936f-6b628d458825","game_id":"2eccd74c-daea-467a-853e-b2088a35f086","is_winner":false,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-08-29T21:47:58.869406+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Mandibulin","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"194ebf2c-4a4f-4704-bfa1-24f701327e03","game_id":"3ec8e659-a5cc-449c-bc16-38cbfae69226","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-09-26T03:14:48.454257+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Dragon Hoard","power_level_snapshot":7.16,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"d297899d-a3c2-4058-8919-6d9e04d1d6bf","game_id":"3ec8e659-a5cc-449c-bc16-38cbfae69226","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-09-26T03:14:48.454257+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Thorin y sus amigos","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"552a3183-6468-47ab-9398-e9fdd52e2a82","game_id":"3ec8e659-a5cc-449c-bc16-38cbfae69226","is_winner":false,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-09-26T03:14:48.454257+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Tidus","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"e642c5e9-8507-49e6-9c5c-9767c7d971cb","game_id":"3ec8e659-a5cc-449c-bc16-38cbfae69226","is_winner":false,"mode_role":null,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-09-26T03:14:48.454257+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"War","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"6644e446-4dbe-4405-bc4a-28898f6f5d97","game_id":"3ec8e659-a5cc-449c-bc16-38cbfae69226","is_winner":true,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-09-26T03:14:48.454257+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Smaug","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"111d488a-8d34-49e3-9f91-0011604bb246","game_id":"5216c1e0-6379-4d5e-80f6-71fa803968a5","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-11-15T05:41:41.565171+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"ProliferElf","power_level_snapshot":6.42,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"86b2414d-7c0a-47cb-bf95-36fb4300054e","game_id":"5216c1e0-6379-4d5e-80f6-71fa803968a5","is_winner":true,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-11-15T05:41:41.565171+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Bardopolis","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"ab20340c-88c2-4d82-a929-7508d50cdbd7","game_id":"5216c1e0-6379-4d5e-80f6-71fa803968a5","is_winner":false,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-11-15T05:41:41.565171+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Lord of the Nazgûl","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"b6739a97-4979-429c-9c13-6984f548a6cb","game_id":"5216c1e0-6379-4d5e-80f6-71fa803968a5","is_winner":false,"mode_role":null,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-11-15T05:41:41.565171+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"XP","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"dd0a6412-e4ec-4d73-adb6-3b5851ca70a4","game_id":"5216c1e0-6379-4d5e-80f6-71fa803968a5","is_winner":false,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-11-15T05:41:41.565171+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Evil-Lyn","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"111d488a-8d34-49e3-9f91-0011604bb246","game_id":"74a87404-f683-45b0-83bc-ef40179a2fa2","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-08-29T02:45:15.914093+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"ProliferElf","power_level_snapshot":6.42,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"3a62f3a9-7e68-48c5-8af8-95080e47fe42","game_id":"74a87404-f683-45b0-83bc-ef40179a2fa2","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-08-29T02:45:15.914093+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Stardew Valley","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"ab20340c-88c2-4d82-a929-7508d50cdbd7","game_id":"74a87404-f683-45b0-83bc-ef40179a2fa2","is_winner":false,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-08-29T02:45:15.914093+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Lord of the Nazgûl","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"64e304e4-9114-4478-a035-c8024009b7fc","game_id":"74a87404-f683-45b0-83bc-ef40179a2fa2","is_winner":true,"mode_role":null,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-08-29T02:45:15.914093+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Sorin","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"f62a0c7e-9570-4eb9-ae30-cf3f63b05585","game_id":"74a87404-f683-45b0-83bc-ef40179a2fa2","is_winner":false,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-08-29T02:45:15.914093+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Eddie","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"194ebf2c-4a4f-4704-bfa1-24f701327e03","game_id":"85926a19-bb73-4d17-852d-fb834066f238","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-11-15T07:03:58.710905+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Dragon Hoard","power_level_snapshot":7.16,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"373278c1-4df4-4823-aa3d-e3e7a82470b3","game_id":"85926a19-bb73-4d17-852d-fb834066f238","is_winner":true,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-11-15T07:03:58.710905+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Squirrel chaos","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"b6739a97-4979-429c-9c13-6984f548a6cb","game_id":"85926a19-bb73-4d17-852d-fb834066f238","is_winner":false,"mode_role":null,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-11-15T07:03:58.710905+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"XP","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"262866fa-c3bd-433a-9b5a-497e2b9e129f","game_id":"85926a19-bb73-4d17-852d-fb834066f238","is_winner":false,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-11-15T07:03:58.710905+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Skeletor","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"111d488a-8d34-49e3-9f91-0011604bb246","game_id":"a1c1f1b3-733a-4f6f-9815-23de80435a74","is_winner":true,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-10-09T23:02:03.691468+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"ProliferElf","power_level_snapshot":6.42,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"be1d10c6-5df1-4b51-9f5e-0477a86883ef","game_id":"a1c1f1b3-733a-4f6f-9815-23de80435a74","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-10-09T23:02:03.691468+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Yennett","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"a4744aa8-95b4-491a-a6e0-50025458e6bd","game_id":"a1c1f1b3-733a-4f6f-9815-23de80435a74","is_winner":false,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-10-09T23:02:03.691468+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Markov","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"e642c5e9-8507-49e6-9c5c-9767c7d971cb","game_id":"a1c1f1b3-733a-4f6f-9815-23de80435a74","is_winner":false,"mode_role":null,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-10-09T23:02:03.691468+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"War","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"2cada767-2ded-487a-82ff-c45b36cc31b8","game_id":"bd26d50a-afb3-4915-8faf-3826fbeef52a","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-12-10T04:56:17.1742+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Radha's eternal fight","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"35c2b75d-d0cb-4ee3-a134-151cf5f0d455","game_id":"bd26d50a-afb3-4915-8faf-3826fbeef52a","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-12-10T04:56:17.1742+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Prosper Tome-Bound","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"552a3183-6468-47ab-9398-e9fdd52e2a82","game_id":"bd26d50a-afb3-4915-8faf-3826fbeef52a","is_winner":false,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-12-10T04:56:17.1742+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Tidus","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"59e94f07-409f-4309-98ac-80f9e2e450f2","game_id":"bd26d50a-afb3-4915-8faf-3826fbeef52a","is_winner":true,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-12-10T04:56:17.1742+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Orko","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"46b92e55-3268-4671-8c39-c718b7d69962","game_id":"bd26d50a-afb3-4915-8faf-3826fbeef52a","is_winner":false,"mode_role":null,"player_id":"fbcb6372-899b-434c-b5f9-8adc587fa36d","created_at":"2026-12-10T04:56:17.1742+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Bant Estrid","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"111d488a-8d34-49e3-9f91-0011604bb246","game_id":"c5a37936-2659-4fba-8db5-69a05e931c74","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-08-29T05:52:07.404518+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"ProliferElf","power_level_snapshot":6.42,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"e1519b6f-a5a8-4738-aff6-d1fdd6cc6fa7","game_id":"c5a37936-2659-4fba-8db5-69a05e931c74","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-08-29T05:52:07.404518+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Radaflash","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"7b185fb4-adb0-420e-9ea9-504e43557dc0","game_id":"c5a37936-2659-4fba-8db5-69a05e931c74","is_winner":false,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-08-29T05:52:07.404518+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Galadriel","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"64e304e4-9114-4478-a035-c8024009b7fc","game_id":"c5a37936-2659-4fba-8db5-69a05e931c74","is_winner":false,"mode_role":null,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-08-29T05:52:07.404518+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Sorin","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"f62a0c7e-9570-4eb9-ae30-cf3f63b05585","game_id":"c5a37936-2659-4fba-8db5-69a05e931c74","is_winner":true,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-08-29T05:52:07.404518+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Eddie","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"194ebf2c-4a4f-4704-bfa1-24f701327e03","game_id":"d896af42-e3f1-4d67-b976-ab2f85d18854","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-10-31T01:32:51.49907+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Dragon Hoard","power_level_snapshot":7.16,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"313cd647-a866-4bb8-94bb-d311f6e81aa9","game_id":"d896af42-e3f1-4d67-b976-ab2f85d18854","is_winner":true,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-10-31T01:32:51.49907+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"The Ur-Sphinx","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"a4744aa8-95b4-491a-a6e0-50025458e6bd","game_id":"d896af42-e3f1-4d67-b976-ab2f85d18854","is_winner":false,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-10-31T01:32:51.49907+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Markov","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"59e94f07-409f-4309-98ac-80f9e2e450f2","game_id":"d896af42-e3f1-4d67-b976-ab2f85d18854","is_winner":false,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-10-31T01:32:51.49907+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Orko","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"194ebf2c-4a4f-4704-bfa1-24f701327e03","game_id":"df4ddf51-e5ea-41c2-888e-1efad892ce3a","is_winner":true,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-10-31T00:02:34.227092+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Dragon Hoard","power_level_snapshot":7.16,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"313cd647-a866-4bb8-94bb-d311f6e81aa9","game_id":"df4ddf51-e5ea-41c2-888e-1efad892ce3a","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-10-31T00:02:34.227092+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"The Ur-Sphinx","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"59e94f07-409f-4309-98ac-80f9e2e450f2","game_id":"df4ddf51-e5ea-41c2-888e-1efad892ce3a","is_winner":false,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-10-31T00:02:34.227092+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Orko","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"194ebf2c-4a4f-4704-bfa1-24f701327e03","game_id":"e364024d-3b72-454d-b615-83d50801cb7c","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-09-26T02:51:25.737624+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Dragon Hoard","power_level_snapshot":7.16,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"d297899d-a3c2-4058-8919-6d9e04d1d6bf","game_id":"e364024d-3b72-454d-b615-83d50801cb7c","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-09-26T02:51:25.737624+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Thorin y sus amigos","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"552a3183-6468-47ab-9398-e9fdd52e2a82","game_id":"e364024d-3b72-454d-b615-83d50801cb7c","is_winner":false,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-09-26T02:51:25.737624+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Tidus","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"e642c5e9-8507-49e6-9c5c-9767c7d971cb","game_id":"e364024d-3b72-454d-b615-83d50801cb7c","is_winner":false,"mode_role":null,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-09-26T02:51:25.737624+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"War","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"6644e446-4dbe-4405-bc4a-28898f6f5d97","game_id":"e364024d-3b72-454d-b615-83d50801cb7c","is_winner":true,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-09-26T02:51:25.737624+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Smaug","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"2cada767-2ded-487a-82ff-c45b36cc31b8","game_id":"ec3e20cc-6fa7-4e5e-95c3-429f85662257","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-10-10T04:18:25.03573+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Radha's eternal fight","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"d297899d-a3c2-4058-8919-6d9e04d1d6bf","game_id":"ec3e20cc-6fa7-4e5e-95c3-429f85662257","is_winner":true,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-10-10T04:18:25.03573+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Thorin y sus amigos","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"a4744aa8-95b4-491a-a6e0-50025458e6bd","game_id":"ec3e20cc-6fa7-4e5e-95c3-429f85662257","is_winner":false,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-10-10T04:18:25.03573+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Markov","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"e642c5e9-8507-49e6-9c5c-9767c7d971cb","game_id":"ec3e20cc-6fa7-4e5e-95c3-429f85662257","is_winner":false,"mode_role":null,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-10-10T04:18:25.03573+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"War","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"eac1f5a4-2130-42e4-bdd6-3732656a67cc","game_id":"f2b5fcf2-4233-4371-ad5e-7391eabec8c4","is_winner":true,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-12-10T00:32:17.508049+00:00","seat_position":null,"bracket_snapshot":2,"deck_name_snapshot":"Sultai Challenge","power_level_snapshot":5.11,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"313cd647-a866-4bb8-94bb-d311f6e81aa9","game_id":"f2b5fcf2-4233-4371-ad5e-7391eabec8c4","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-12-10T00:32:17.508049+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"The Ur-Sphinx","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"6644e446-4dbe-4405-bc4a-28898f6f5d97","game_id":"f2b5fcf2-4233-4371-ad5e-7391eabec8c4","is_winner":false,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-12-10T00:32:17.508049+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Smaug","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"46b92e55-3268-4671-8c39-c718b7d69962","game_id":"f2b5fcf2-4233-4371-ad5e-7391eabec8c4","is_winner":false,"mode_role":null,"player_id":"fbcb6372-899b-434c-b5f9-8adc587fa36d","created_at":"2026-12-10T00:32:17.508049+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Bant Estrid","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"194ebf2c-4a4f-4704-bfa1-24f701327e03","game_id":"f3f25645-74c8-40b1-9f36-33e4dd6a3481","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-08-29T15:43:45.572855+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Dragon Hoard","power_level_snapshot":7.16,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"86b2414d-7c0a-47cb-bf95-36fb4300054e","game_id":"f3f25645-74c8-40b1-9f36-33e4dd6a3481","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-08-29T15:43:45.572855+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Bardopolis","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"7b185fb4-adb0-420e-9ea9-504e43557dc0","game_id":"f3f25645-74c8-40b1-9f36-33e4dd6a3481","is_winner":true,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-08-29T15:43:45.572855+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Galadriel","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"0bfe1008-a924-4c16-a0f6-e1a048dd246a","game_id":"f3f25645-74c8-40b1-9f36-33e4dd6a3481","is_winner":false,"mode_role":null,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-08-29T15:43:45.572855+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Counter Annihilation","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"44b97e09-3088-406b-b7b7-c8ddd736433b","game_id":"f4206c4e-a493-4830-8868-8e40e1e22ebd","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-11-09T21:48:01.661445+00:00","seat_position":null,"bracket_snapshot":2,"deck_name_snapshot":"The Void","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"c825038c-0afc-4e99-91a7-4949d06dab31","game_id":"f4206c4e-a493-4830-8868-8e40e1e22ebd","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-11-09T21:48:01.661445+00:00","seat_position":null,"bracket_snapshot":2,"deck_name_snapshot":"Everforger","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"44b84d63-22da-4cc2-9e55-87e4b6f68ccd","game_id":"f4206c4e-a493-4830-8868-8e40e1e22ebd","is_winner":true,"mode_role":null,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","created_at":"2026-11-09T21:48:01.661445+00:00","seat_position":null,"bracket_snapshot":2,"deck_name_snapshot":"Miracle Man","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"1b200120-538b-4101-9ff1-50c71d40ddde","game_id":"f4206c4e-a493-4830-8868-8e40e1e22ebd","is_winner":false,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-11-09T21:48:01.661445+00:00","seat_position":null,"bracket_snapshot":2,"deck_name_snapshot":"KRAAAAAANG!","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"111d488a-8d34-49e3-9f91-0011604bb246","game_id":"f4749dd9-8511-4d69-b95a-6188d90a9905","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-12-10T03:58:55.233028+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"ProliferElf","power_level_snapshot":6.42,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"35c2b75d-d0cb-4ee3-a134-151cf5f0d455","game_id":"f4749dd9-8511-4d69-b95a-6188d90a9905","is_winner":false,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-12-10T03:58:55.233028+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Prosper Tome-Bound","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"552a3183-6468-47ab-9398-e9fdd52e2a82","game_id":"f4749dd9-8511-4d69-b95a-6188d90a9905","is_winner":true,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-12-10T03:58:55.233028+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Tidus","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"6644e446-4dbe-4405-bc4a-28898f6f5d97","game_id":"f4749dd9-8511-4d69-b95a-6188d90a9905","is_winner":false,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-12-10T03:58:55.233028+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Smaug","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"46b92e55-3268-4671-8c39-c718b7d69962","game_id":"f4749dd9-8511-4d69-b95a-6188d90a9905","is_winner":false,"mode_role":null,"player_id":"fbcb6372-899b-434c-b5f9-8adc587fa36d","created_at":"2026-12-10T03:58:55.233028+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Bant Estrid","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"2cada767-2ded-487a-82ff-c45b36cc31b8","game_id":"fa4f533e-12af-41f0-a9c3-49d241c7e1b9","is_winner":false,"mode_role":null,"player_id":"66637425-417c-460d-bd81-c3477b266c83","created_at":"2026-10-31T05:11:12.344206+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Radha's eternal fight","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"d297899d-a3c2-4058-8919-6d9e04d1d6bf","game_id":"fa4f533e-12af-41f0-a9c3-49d241c7e1b9","is_winner":true,"mode_role":null,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-10-31T05:11:12.344206+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Thorin y sus amigos","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"a4744aa8-95b4-491a-a6e0-50025458e6bd","game_id":"fa4f533e-12af-41f0-a9c3-49d241c7e1b9","is_winner":false,"mode_role":null,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","created_at":"2026-10-31T05:11:12.344206+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Markov","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false},
    {"deck_id":"262866fa-c3bd-433a-9b5a-497e2b9e129f","game_id":"fa4f533e-12af-41f0-a9c3-49d241c7e1b9","is_winner":false,"mode_role":null,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-10-31T05:11:12.344206+00:00","seat_position":null,"bracket_snapshot":3,"deck_name_snapshot":"Skeletor","power_level_snapshot":null,"commander_cmc_snapshot":null,"has_companion_snapshot":false,"color_identity_snapshot":null,"has_background_snapshot":false,"has_partner_commanders_snapshot":false}
  ],
  "new_categories": [
    {"id":"79367ff9-015c-453d-b466-a81f458725b4","name":"Misc","version":1,"created_at":"2026-12-15T21:16:32.039165+00:00","updated_at":"2026-12-15T21:16:32.039165+00:00","display_order":120}
  ],
  "new_achievements": [
    {"id":"ccb81ded-5315-4435-a872-3d36d02f4191","code":"plane-walker","name":"Plane walker","version":1,"category":"Deck building","created_at":"2026-08-29T11:18:23.490057+00:00","updated_at":"2026-08-29T11:18:23.490057+00:00","archived_at":null,"description":"Ganar una partida con un mazo que use un Planeswalker como commander","display_order":53,"created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"622435b2-323b-4265-bb60-51cb6b455eaf","code":"here-we-go-again","name":"Here we go again...","version":1,"category":"Misc","created_at":"2026-08-30T16:43:17.001515+00:00","updated_at":"2026-08-30T16:43:17.001515+00:00","archived_at":null,"description":"Pagar al menos 10 de maná de Commander Tax","display_order":800,"created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"}
  ],
  "new_automation_rules": [
    {"id":"397d983a-5513-4ee9-b09c-e70efa856f13","version":1,"rule_type":"GAME_FACT","created_at":"2026-12-17T17:10:43.808024+00:00","updated_at":"2026-12-17T17:10:43.808024+00:00","archived_at":null,"achievement_id":"e233b5da-b29d-48a0-980a-e934b4bb4b83","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"56fcbcba-967a-4edb-8bd6-e775917476bf","version":1,"rule_type":"GAME_MODE_WIN","created_at":"2026-12-15T21:41:47.300298+00:00","updated_at":"2026-12-15T21:41:47.300298+00:00","archived_at":null,"achievement_id":"be6077f6-eded-402f-9576-24a4fe637dbe","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"66daac2d-99c2-420c-ac7e-448053c52d29","version":1,"rule_type":"GAME_FACT","created_at":"2026-12-15T21:49:47.902908+00:00","updated_at":"2026-12-15T21:49:47.902908+00:00","archived_at":null,"achievement_id":"965dce68-74b8-42a6-bbee-b95fdc02b858","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"b5498de7-6ed8-40de-b1a0-5f2a7bdba7a6","version":1,"rule_type":"GAME_FACT","created_at":"2026-12-15T21:50:21.69698+00:00","updated_at":"2026-12-15T21:50:21.69698+00:00","archived_at":null,"achievement_id":"6f45125e-5860-4ca8-bbf8-3217c470b514","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"d48fe9f3-6c4f-4bf7-8035-697c9f010e8a","version":1,"rule_type":"GAME_MODE_WIN","created_at":"2026-12-15T21:41:39.068725+00:00","updated_at":"2026-12-15T21:41:39.068725+00:00","archived_at":null,"achievement_id":"e05134a3-4930-482c-a2e9-afa780646088","created_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"}
  ],
  "new_fact_rules": [
    {"rule_id":"397d983a-5513-4ee9-b09c-e70efa856f13","recipient":"WINNER","display_order":0},
    {"rule_id":"66daac2d-99c2-420c-ac7e-448053c52d29","recipient":"WINNER","display_order":0},
    {"rule_id":"b5498de7-6ed8-40de-b1a0-5f2a7bdba7a6","recipient":"WINNER","display_order":0}
  ],
  "new_mode_rules": [
    {"rule_id":"56fcbcba-967a-4edb-8bd6-e775917476bf","winner_role":null,"game_mode_code":"ASTERISK"},
    {"rule_id":"d48fe9f3-6c4f-4bf7-8035-697c9f010e8a","winner_role":null,"game_mode_code":"PENTAGON"}
  ],
  "new_conditions": [
    {"id":"d1e76fe8-df28-4cb2-9d2c-b06b530c9569","rule_id":"397d983a-5513-4ee9-b09c-e70efa856f13","fact_key":"COMMANDER_CMC","operator":"BETWEEN","display_order":0,"condition_value":[8,10]},
    {"id":"92cbaf90-9ba8-46c4-9471-f4c7cef7e377","rule_id":"66daac2d-99c2-420c-ac7e-448053c52d29","fact_key":"DECK_POWER_LEVEL","operator":"EQ","display_order":0,"condition_value":6.66},
    {"id":"8ec1dd56-f792-421d-9692-af423664ecbf","rule_id":"b5498de7-6ed8-40de-b1a0-5f2a7bdba7a6","fact_key":"DECK_POWER_LEVEL","operator":"BETWEEN","display_order":0,"condition_value":[6.7,6.79]}
  ],
  "new_grants": [
    {"notes":"ProliferElf","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"a1c1f1b3-733a-4f6f-9815-23de80435a74","version":1,"player_id":"66637425-417c-460d-bd81-c3477b266c83","granted_at":"2026-10-09T23:03:22.27067+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"003d8a92-5bcc-4b51-adfe-84f95519fd91","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Sultai Challenge","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"f2b5fcf2-4233-4371-ad5e-7391eabec8c4","version":1,"player_id":"66637425-417c-460d-bd81-c3477b266c83","granted_at":"2026-12-10T00:33:21.357079+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"17ce8ccc-5fdb-4e06-9ba2-56bf15089479","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Sultai Challenge","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"f2b5fcf2-4233-4371-ad5e-7391eabec8c4","version":1,"player_id":"66637425-417c-460d-bd81-c3477b266c83","granted_at":"2026-12-10T00:33:04.170347+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"2360db6f-d485-4cc5-91e5-8e156a34edba","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Sultai Challenge","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"f2b5fcf2-4233-4371-ad5e-7391eabec8c4","version":1,"player_id":"66637425-417c-460d-bd81-c3477b266c83","granted_at":"2026-12-10T00:34:53.39713+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"828fc988-a252-443f-b485-7bc97719046b","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"ProliferElf","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"a1c1f1b3-733a-4f6f-9815-23de80435a74","version":1,"player_id":"66637425-417c-460d-bd81-c3477b266c83","granted_at":"2026-10-09T23:02:58.595782+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"c2c1dd04-9d0a-41cb-a93d-f6179ecc4eca","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"ProliferElf","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"a1c1f1b3-733a-4f6f-9815-23de80435a74","version":1,"player_id":"66637425-417c-460d-bd81-c3477b266c83","granted_at":"2026-10-09T23:02:26.406179+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"d2cb6078-7c7a-475e-bd8d-df4b32e12a05","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"ProliferElf","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"a1c1f1b3-733a-4f6f-9815-23de80435a74","version":1,"player_id":"66637425-417c-460d-bd81-c3477b266c83","granted_at":"2026-10-09T23:03:45.408161+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"e9815aa2-ae5e-4064-a88c-42e286644f5e","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"ProliferElf","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"a1c1f1b3-733a-4f6f-9815-23de80435a74","version":1,"player_id":"66637425-417c-460d-bd81-c3477b266c83","granted_at":"2026-10-09T23:02:43.458831+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"eea015ec-955a-4419-976c-3a4f0c0eed36","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Thorin y sus amigos","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"ec3e20cc-6fa7-4e5e-95c3-429f85662257","version":1,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","granted_at":"2026-10-10T04:19:53.394332+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"046f1fa8-f079-43e8-9443-7843f619940a","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Thorin y sus amigos","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"ec3e20cc-6fa7-4e5e-95c3-429f85662257","version":1,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","granted_at":"2026-10-10T04:18:47.860847+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"0f96ccf1-72bf-4170-a81e-e568091ee37b","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"The Ur-Sphinx","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"d896af42-e3f1-4d67-b976-ab2f85d18854","version":1,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","granted_at":"2026-10-31T01:34:01.207722+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"1de5eace-5e7b-4659-8ade-f723a8c4306d","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Thorin y sus amigos","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"ec3e20cc-6fa7-4e5e-95c3-429f85662257","version":1,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","granted_at":"2026-10-10T04:19:05.42571+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"2562722c-e6db-43f6-a649-7838eb3b225e","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"SephiGOD","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"2eccd74c-daea-467a-853e-b2088a35f086","version":1,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","granted_at":"2026-08-30T17:06:00.434276+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"2529a6a1-93bc-4d41-99ca-283b9d6594c4","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"SephiGOD","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"2eccd74c-daea-467a-853e-b2088a35f086","version":1,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","granted_at":"2026-08-30T17:04:34.479906+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"52530dbf-4616-4c68-9442-10787a5f4927","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Bardopolis","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"1571e40f-4456-4662-9b27-43f3109e3531","version":1,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","granted_at":"2026-08-29T18:52:08.173741+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"be6077f6-eded-402f-9576-24a4fe637dbe","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Prosper Tome-Bound","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"f4749dd9-8511-4d69-b95a-6188d90a9905","version":2,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","granted_at":"2026-12-10T03:59:23.667632+00:00","revoked_at":"2026-12-10T03:59:38.501627+00:00","grant_source":"MANUAL","achievement_id":"c59b9336-16cf-41e8-b249-eab503f1cd06","revocation_source":"MANUAL","granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","automatic_snapshot_id":null},
    {"notes":"The Ur-Sphinx","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"d896af42-e3f1-4d67-b976-ab2f85d18854","version":1,"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","granted_at":"2026-10-31T01:33:11.10127+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"e233b5da-b29d-48a0-980a-e934b4bb4b83","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Markov","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"129eef83-048e-4bb2-a601-209a7ce70c9a","version":1,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","granted_at":"2026-10-31T03:55:27.930595+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"00f2cd76-0254-4a2f-895f-0e37d60447ae","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Markov","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"129eef83-048e-4bb2-a601-209a7ce70c9a","version":1,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","granted_at":"2026-10-31T03:55:06.046489+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"54d0ac4e-9e6d-4d12-999c-61333408a670","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Galadriel","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"f3f25645-74c8-40b1-9f36-33e4dd6a3481","version":1,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","granted_at":"2026-08-29T15:47:16.184748+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"947ed7fb-967b-4eca-8cab-732d20dd8ea8","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Galadriel","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"f3f25645-74c8-40b1-9f36-33e4dd6a3481","version":1,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","granted_at":"2026-08-29T15:45:10.622101+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"b75e1ac7-89b2-4761-99fd-b84d5fd04d9c","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Galadriel","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"f3f25645-74c8-40b1-9f36-33e4dd6a3481","version":1,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","granted_at":"2026-08-29T15:47:46.105949+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"cf180a93-b2ed-47f6-90c5-34174f9118dd","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Tidus","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"f4749dd9-8511-4d69-b95a-6188d90a9905","version":1,"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","granted_at":"2026-12-10T04:01:06.139025+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"e7037f66-c37f-4bf8-9731-73186c7ba431","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Sorin","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"74a87404-f683-45b0-83bc-ef40179a2fa2","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-08-29T02:48:35.815659+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"02a2b9a9-1ae2-4c19-96a1-b3ca3951d902","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Sorin","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"74a87404-f683-45b0-83bc-ef40179a2fa2","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-08-29T02:46:48.870674+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"0f96ccf1-72bf-4170-a81e-e568091ee37b","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Sorin","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"74a87404-f683-45b0-83bc-ef40179a2fa2","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-08-29T02:47:16.049467+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"1417479b-3ec8-469d-b1d2-9af7858d477f","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Praetorian","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"2eccd74c-daea-467a-853e-b2088a35f086","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-08-30T17:00:57.480228+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"14567584-9303-4600-9c99-2cb488597005","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Counter Annihilation","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"1571e40f-4456-4662-9b27-43f3109e3531","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-08-29T18:51:45.553184+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"15a06e25-499b-4ebb-b747-78db082c173f","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Sorin","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"74a87404-f683-45b0-83bc-ef40179a2fa2","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-08-29T02:48:59.122498+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"16c83b57-db9f-4280-bc02-143ab68f4217","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Miracle Man","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"f4206c4e-a493-4830-8868-8e40e1e22ebd","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-11-09T21:48:53.721853+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"437dceab-5cb7-41b7-891c-1462daebe438","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Counter Annihilation","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"1571e40f-4456-4662-9b27-43f3109e3531","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-08-29T18:50:16.111155+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"54226af1-5f74-433a-9c16-6be912d7c0e6","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Miracle Man","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"f4206c4e-a493-4830-8868-8e40e1e22ebd","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-11-09T21:48:39.113123+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"54d0ac4e-9e6d-4d12-999c-61333408a670","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Counter Annihilation","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"1571e40f-4456-4662-9b27-43f3109e3531","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-08-29T18:51:03.85166+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"be6077f6-eded-402f-9576-24a4fe637dbe","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Sorin","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"74a87404-f683-45b0-83bc-ef40179a2fa2","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-08-29T02:47:49.394797+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"c2c1dd04-9d0a-41cb-a93d-f6179ecc4eca","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"War","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"1561b2bc-bf49-4ebf-8a3a-c01c8a4ba35b","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-09-26T06:30:54.032497+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"c59b9336-16cf-41e8-b249-eab503f1cd06","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"War","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"1561b2bc-bf49-4ebf-8a3a-c01c8a4ba35b","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-09-26T06:30:30.259091+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"ce319c0e-2654-4e0f-a874-25ac870bc6bd","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Miracle Man","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"f4206c4e-a493-4830-8868-8e40e1e22ebd","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-11-09T21:49:19.930507+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"cf180a93-b2ed-47f6-90c5-34174f9118dd","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Counter Annihilation","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"1571e40f-4456-4662-9b27-43f3109e3531","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-08-29T18:49:38.406551+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"d2cb6078-7c7a-475e-bd8d-df4b32e12a05","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Sorin","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"74a87404-f683-45b0-83bc-ef40179a2fa2","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-08-29T02:49:19.010769+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"e7037f66-c37f-4bf8-9731-73186c7ba431","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Counter Annihilation","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"1571e40f-4456-4662-9b27-43f3109e3531","version":1,"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","granted_at":"2026-08-29T18:50:36.807454+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"e90acb24-7dc1-4f1a-b69d-d74900a4de1e","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Eddie","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"c5a37936-2659-4fba-8db5-69a05e931c74","version":1,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","granted_at":"2026-08-29T05:53:24.077856+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"17ce8ccc-5fdb-4e06-9ba2-56bf15089479","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Orko","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"bd26d50a-afb3-4915-8faf-3826fbeef52a","version":1,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","granted_at":"2026-12-10T04:57:02.47491+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"42df551f-eedb-4496-aef5-5b5937e16a15","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Eddie","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"c5a37936-2659-4fba-8db5-69a05e931c74","version":1,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","granted_at":"2026-08-29T05:54:36.412542+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"828fc988-a252-443f-b485-7bc97719046b","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Orko","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"bd26d50a-afb3-4915-8faf-3826fbeef52a","version":1,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","granted_at":"2026-12-10T04:57:20.149666+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"b211840a-2a51-418d-88e9-d799cf930f7c","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Orko","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"bd26d50a-afb3-4915-8faf-3826fbeef52a","version":1,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","granted_at":"2026-12-10T04:56:43.874292+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"d2cb6078-7c7a-475e-bd8d-df4b32e12a05","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Smaug","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"e364024d-3b72-454d-b615-83d50801cb7c","version":1,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","granted_at":"2026-09-26T06:32:20.498708+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"e05134a3-4930-482c-a2e9-afa780646088","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Eddie","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"c5a37936-2659-4fba-8db5-69a05e931c74","version":1,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","granted_at":"2026-08-29T05:53:54.49322+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"e7037f66-c37f-4bf8-9731-73186c7ba431","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null},
    {"notes":"Eddie","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","game_id":"c5a37936-2659-4fba-8db5-69a05e931c74","version":1,"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","granted_at":"2026-08-29T05:53:05.61705+00:00","revoked_at":null,"grant_source":"MANUAL","achievement_id":"f233eaf7-c38d-4947-98c2-0bcc63ee0a88","revocation_source":null,"granted_by_player_id":"66637425-417c-460d-bd81-c3477b266c83","revoked_by_player_id":null,"automatic_snapshot_id":null}
  ],
  "new_suppressions": [
    {"pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","created_at":"2026-12-10T03:59:38.501627+00:00","achievement_id":"c59b9336-16cf-41e8-b249-eab503f1cd06","suppressed_by_player_id":"66637425-417c-460d-bd81-c3477b266c83"}
  ],
  "new_audit_events": [
    {"id":"c0cd834d-3224-45ca-8d78-aceefd30acca","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":5},"entity_id":"74a87404-f683-45b0-83bc-ef40179a2fa2","created_at":"2026-08-29T02:45:15.914093+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"c311d4cd-6353-4d5f-884d-528686b04e39","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"74a87404-f683-45b0-83bc-ef40179a2fa2"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:0f96ccf1-72bf-4170-a81e-e568091ee37b","created_at":"2026-08-29T02:46:48.870674+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"156480c8-ad42-4725-b4bd-28b74dbd0d81","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"74a87404-f683-45b0-83bc-ef40179a2fa2"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:1417479b-3ec8-469d-b1d2-9af7858d477f","created_at":"2026-08-29T02:47:16.049467+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"0f90ce3e-e7c7-49d3-9709-5c63afa46485","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"74a87404-f683-45b0-83bc-ef40179a2fa2"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:c2c1dd04-9d0a-41cb-a93d-f6179ecc4eca","created_at":"2026-08-29T02:47:49.394797+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"cccbbfe1-8873-4af1-b779-b54042b0f84f","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"74a87404-f683-45b0-83bc-ef40179a2fa2"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:02a2b9a9-1ae2-4c19-96a1-b3ca3951d902","created_at":"2026-08-29T02:48:35.815659+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"ab3346d7-c3f4-466a-80ae-bb5a06f1e15f","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"74a87404-f683-45b0-83bc-ef40179a2fa2"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:16c83b57-db9f-4280-bc02-143ab68f4217","created_at":"2026-08-29T02:48:59.122498+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"b90e19f4-24be-482f-9648-46c082b0df9a","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"74a87404-f683-45b0-83bc-ef40179a2fa2"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:e7037f66-c37f-4bf8-9731-73186c7ba431","created_at":"2026-08-29T02:49:19.010769+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"2abeac9b-b9e7-476a-b423-ce4da144c269","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":5},"entity_id":"c5a37936-2659-4fba-8db5-69a05e931c74","created_at":"2026-08-29T05:52:07.404518+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"97166f49-e759-4d0d-844e-df13d557bd36","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"c5a37936-2659-4fba-8db5-69a05e931c74"},"entity_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff:f233eaf7-c38d-4947-98c2-0bcc63ee0a88","created_at":"2026-08-29T05:53:05.61705+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"0ca15df9-2f2d-40d9-9431-21728dfeaf4c","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"c5a37936-2659-4fba-8db5-69a05e931c74"},"entity_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff:17ce8ccc-5fdb-4e06-9ba2-56bf15089479","created_at":"2026-08-29T05:53:24.077856+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"e4490eb0-9c49-482b-bd82-4a6ab9f960ef","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"c5a37936-2659-4fba-8db5-69a05e931c74"},"entity_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff:e7037f66-c37f-4bf8-9731-73186c7ba431","created_at":"2026-08-29T05:53:54.49322+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"146cdfdd-89d0-4527-90fc-0585037893e9","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"c5a37936-2659-4fba-8db5-69a05e931c74"},"entity_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff:828fc988-a252-443f-b485-7bc97719046b","created_at":"2026-08-29T05:54:36.412542+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"fc8e693a-57c1-41d2-a57e-c9a837818b3b","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":4},"entity_id":"f3f25645-74c8-40b1-9f36-33e4dd6a3481","created_at":"2026-08-29T15:43:45.572855+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"a449887f-d4be-48e4-a64d-a001c74ceb4e","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"f3f25645-74c8-40b1-9f36-33e4dd6a3481"},"entity_id":"a8c1c096-3ada-4170-a95f-e2695310cda4:b75e1ac7-89b2-4761-99fd-b84d5fd04d9c","created_at":"2026-08-29T15:45:10.622101+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"5909a695-5acf-434a-9739-20bb249b0e46","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"f3f25645-74c8-40b1-9f36-33e4dd6a3481"},"entity_id":"a8c1c096-3ada-4170-a95f-e2695310cda4:947ed7fb-967b-4eca-8cab-732d20dd8ea8","created_at":"2026-08-29T15:47:16.184748+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"461b6c60-9f4a-41a0-8011-0c5b8b799fcd","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"f3f25645-74c8-40b1-9f36-33e4dd6a3481"},"entity_id":"a8c1c096-3ada-4170-a95f-e2695310cda4:cf180a93-b2ed-47f6-90c5-34174f9118dd","created_at":"2026-08-29T15:47:46.105949+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"db9cb0a1-d22a-4c8b-a337-77b3b8eafe76","action":"MEMBER_ADDED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"role":"GUEST"},"entity_id":"0274335e-c251-4a9f-90a7-6450c99aa285","created_at":"2026-08-29T16:38:58.673457+00:00","entity_type":"player","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"c3d91070-8e8f-448f-981d-e58735558e35","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":6},"entity_id":"1571e40f-4456-4662-9b27-43f3109e3531","created_at":"2026-08-29T18:48:21.015546+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"12b7c894-0724-4836-bad2-d8cf1ee21fa3","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"1571e40f-4456-4662-9b27-43f3109e3531"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:d2cb6078-7c7a-475e-bd8d-df4b32e12a05","created_at":"2026-08-29T18:49:38.406551+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"a71745b5-7e66-4e1b-9feb-b915451b7f69","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"1571e40f-4456-4662-9b27-43f3109e3531"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:54226af1-5f74-433a-9c16-6be912d7c0e6","created_at":"2026-08-29T18:50:16.111155+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"d05c43b4-3fc6-4179-b9ae-5e9ecf0d4007","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"1571e40f-4456-4662-9b27-43f3109e3531"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:e90acb24-7dc1-4f1a-b69d-d74900a4de1e","created_at":"2026-08-29T18:50:36.807454+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"6d4d7556-e967-4464-87aa-3ebdb0c58a20","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"1571e40f-4456-4662-9b27-43f3109e3531"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:be6077f6-eded-402f-9576-24a4fe637dbe","created_at":"2026-08-29T18:51:03.85166+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"cf150098-7be6-462f-a7f9-29e0cf415511","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"1571e40f-4456-4662-9b27-43f3109e3531"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:15a06e25-499b-4ebb-b747-78db082c173f","created_at":"2026-08-29T18:51:45.553184+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"bc1e9e95-9b42-4d91-97e5-e4c2bf2a585a","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"1571e40f-4456-4662-9b27-43f3109e3531"},"entity_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f:be6077f6-eded-402f-9576-24a4fe637dbe","created_at":"2026-08-29T18:52:08.173741+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"e7d7d9ff-3953-4c7b-8638-549324daf9a1","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":6},"entity_id":"2eccd74c-daea-467a-853e-b2088a35f086","created_at":"2026-08-29T21:47:58.869406+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"2042f046-3e13-4cce-b45c-ed736ea4334d","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"2eccd74c-daea-467a-853e-b2088a35f086"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:14567584-9303-4600-9c99-2cb488597005","created_at":"2026-08-30T17:00:57.480228+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"5d92ae1e-6155-4180-8f25-8a8adf5eb49c","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"2eccd74c-daea-467a-853e-b2088a35f086"},"entity_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f:52530dbf-4616-4c68-9442-10787a5f4927","created_at":"2026-08-30T17:04:34.479906+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"61ec9815-db15-432c-a887-b4a3b8dd3bba","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"2eccd74c-daea-467a-853e-b2088a35f086"},"entity_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f:4019957b-68ff-47d5-8053-686fca7b40a3","created_at":"2026-08-30T17:06:00.434276+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"17351aef-81fb-49e5-939b-8883a1c27cc4","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":5},"entity_id":"e364024d-3b72-454d-b615-83d50801cb7c","created_at":"2026-09-26T02:51:25.737624+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"f209bfaf-c419-4601-b801-37b11e9f3819","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":5},"entity_id":"3ec8e659-a5cc-449c-bc16-38cbfae69226","created_at":"2026-09-26T03:14:48.454257+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"31f0cebf-82c5-43f1-94a2-3e1244ddfb26","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":5},"entity_id":"1561b2bc-bf49-4ebf-8a3a-c01c8a4ba35b","created_at":"2026-09-26T06:30:05.567167+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"a18b3f40-acfd-4aae-9630-bebec01a7444","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"1561b2bc-bf49-4ebf-8a3a-c01c8a4ba35b"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:ce319c0e-2654-4e0f-a874-25ac870bc6bd","created_at":"2026-09-26T06:30:30.259091+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"522fb156-582e-4a9c-b911-286b2fb33803","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"1561b2bc-bf49-4ebf-8a3a-c01c8a4ba35b"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:c59b9336-16cf-41e8-b249-eab503f1cd06","created_at":"2026-09-26T06:30:54.032497+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"d88aa7a6-517a-43d4-a1be-addc5876ee51","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"e364024d-3b72-454d-b615-83d50801cb7c"},"entity_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff:e05134a3-4930-482c-a2e9-afa780646088","created_at":"2026-09-26T06:32:20.498708+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"a181d733-9359-4b01-9091-c0a34fce9c9e","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":4},"entity_id":"a1c1f1b3-733a-4f6f-9815-23de80435a74","created_at":"2026-10-09T23:02:03.691468+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"e3b18ec3-b1f8-42dd-8d3b-c29bde8c7b34","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"a1c1f1b3-733a-4f6f-9815-23de80435a74"},"entity_id":"66637425-417c-460d-bd81-c3477b266c83:d2cb6078-7c7a-475e-bd8d-df4b32e12a05","created_at":"2026-10-09T23:02:26.406179+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"94a17f2c-9331-4919-8251-94a9a8799a7d","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"a1c1f1b3-733a-4f6f-9815-23de80435a74"},"entity_id":"66637425-417c-460d-bd81-c3477b266c83:eea015ec-955a-4419-976c-3a4f0c0eed36","created_at":"2026-10-09T23:02:43.458831+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"21860bab-878e-4ec0-8034-7470a1096924","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"a1c1f1b3-733a-4f6f-9815-23de80435a74"},"entity_id":"66637425-417c-460d-bd81-c3477b266c83:c2c1dd04-9d0a-41cb-a93d-f6179ecc4eca","created_at":"2026-10-09T23:02:58.595782+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"e6bd2de5-3045-48ca-94de-b520018a9296","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"a1c1f1b3-733a-4f6f-9815-23de80435a74"},"entity_id":"66637425-417c-460d-bd81-c3477b266c83:003d8a92-5bcc-4b51-adfe-84f95519fd91","created_at":"2026-10-09T23:03:22.27067+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"eb29c237-a333-4a1f-801f-4ceee8b1ca2a","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"a1c1f1b3-733a-4f6f-9815-23de80435a74"},"entity_id":"66637425-417c-460d-bd81-c3477b266c83:e9815aa2-ae5e-4064-a88c-42e286644f5e","created_at":"2026-10-09T23:03:45.408161+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"093fc735-ee8c-4dd3-a7fc-5b0d2f97baf5","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":4},"entity_id":"ec3e20cc-6fa7-4e5e-95c3-429f85662257","created_at":"2026-10-10T04:18:25.03573+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"552cfa86-31d2-4e71-8509-628047b85ff4","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"ec3e20cc-6fa7-4e5e-95c3-429f85662257"},"entity_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f:0f96ccf1-72bf-4170-a81e-e568091ee37b","created_at":"2026-10-10T04:18:47.860847+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"c516d5f8-85bd-49f2-a8de-894b692aa6b9","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"ec3e20cc-6fa7-4e5e-95c3-429f85662257"},"entity_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f:2562722c-e6db-43f6-a649-7838eb3b225e","created_at":"2026-10-10T04:19:05.42571+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"40e52421-dbc7-4bd9-a2a3-b535ec45e47d","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"ec3e20cc-6fa7-4e5e-95c3-429f85662257"},"entity_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f:046f1fa8-f079-43e8-9443-7843f619940a","created_at":"2026-10-10T04:19:53.394332+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"fa96996d-c5d7-4652-94da-2b226bfb8a93","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":3},"entity_id":"df4ddf51-e5ea-41c2-888e-1efad892ce3a","created_at":"2026-10-31T00:02:34.227092+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"eeb9a36f-19c3-455a-9dd3-72d9e2ec8baa","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":4},"entity_id":"d896af42-e3f1-4d67-b976-ab2f85d18854","created_at":"2026-10-31T01:32:51.49907+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"531c5f5d-48f5-4ec8-bad6-68d49027df8c","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"d896af42-e3f1-4d67-b976-ab2f85d18854"},"entity_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f:e233b5da-b29d-48a0-980a-e934b4bb4b83","created_at":"2026-10-31T01:33:11.10127+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"76465fb4-8b98-42d1-bf77-6c5c98112c66","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"d896af42-e3f1-4d67-b976-ab2f85d18854"},"entity_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f:1de5eace-5e7b-4659-8ade-f723a8c4306d","created_at":"2026-10-31T01:34:01.207722+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"ed046df7-22f1-43f9-83ac-a36c3f248843","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":4},"entity_id":"129eef83-048e-4bb2-a601-209a7ce70c9a","created_at":"2026-10-31T03:54:19.502365+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"e7467725-4bcb-4b70-ba45-e5f3f22f442c","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"129eef83-048e-4bb2-a601-209a7ce70c9a"},"entity_id":"a8c1c096-3ada-4170-a95f-e2695310cda4:54d0ac4e-9e6d-4d12-999c-61333408a670","created_at":"2026-10-31T03:55:06.046489+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"3ad8fca6-4d83-4e05-a2fb-24dc4e34baa8","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"129eef83-048e-4bb2-a601-209a7ce70c9a"},"entity_id":"a8c1c096-3ada-4170-a95f-e2695310cda4:00f2cd76-0254-4a2f-895f-0e37d60447ae","created_at":"2026-10-31T03:55:27.930595+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"affacfc9-14e4-43f0-859f-5813906bde05","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":4},"entity_id":"fa4f533e-12af-41f0-a9c3-49d241c7e1b9","created_at":"2026-10-31T05:11:12.344206+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"0ce68b4a-dc35-4b96-b92c-4a101060f3a8","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":4},"entity_id":"f4206c4e-a493-4830-8868-8e40e1e22ebd","created_at":"2026-11-09T21:48:01.661445+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"afc97294-1639-47cc-b969-f9abcd4d52f8","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"f4206c4e-a493-4830-8868-8e40e1e22ebd"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:54d0ac4e-9e6d-4d12-999c-61333408a670","created_at":"2026-11-09T21:48:39.113123+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"f4e7e3d0-1a92-499d-b1b2-6f44e71aeb1f","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"f4206c4e-a493-4830-8868-8e40e1e22ebd"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:437dceab-5cb7-41b7-891c-1462daebe438","created_at":"2026-11-09T21:48:53.721853+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"f6fb414c-db13-4c42-bfc8-0ffcb062134d","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"f4206c4e-a493-4830-8868-8e40e1e22ebd"},"entity_id":"b199cf48-8d93-482a-aade-f685f1093a61:cf180a93-b2ed-47f6-90c5-34174f9118dd","created_at":"2026-11-09T21:49:19.930507+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"97c6c4d4-e972-42d8-beec-623332e0ad3b","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":4},"entity_id":"1a5ec7f1-831d-4e75-9723-c02377670b15","created_at":"2026-11-15T00:30:41.680776+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"785aef3c-7b9b-4007-8b58-ce305a3b0312","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":5},"entity_id":"5216c1e0-6379-4d5e-80f6-71fa803968a5","created_at":"2026-11-15T05:41:41.565171+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"9d2c4921-c869-4645-990b-371eded96c0b","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":4},"entity_id":"85926a19-bb73-4d17-852d-fb834066f238","created_at":"2026-11-15T07:03:58.710905+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"ceac25ec-aae8-4d38-ba47-f9547f6d7332","action":"MEMBER_ADDED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"role":"GUEST"},"entity_id":"fbcb6372-899b-434c-b5f9-8adc587fa36d","created_at":"2026-12-10T00:19:27.581039+00:00","entity_type":"player","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"e1ee30ea-201b-4e6e-99bb-1c56cba2f43f","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":4},"entity_id":"f2b5fcf2-4233-4371-ad5e-7391eabec8c4","created_at":"2026-12-10T00:32:17.508049+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"5174b5f6-d745-4385-8d29-35516d9fddda","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"f2b5fcf2-4233-4371-ad5e-7391eabec8c4"},"entity_id":"66637425-417c-460d-bd81-c3477b266c83:2360db6f-d485-4cc5-91e5-8e156a34edba","created_at":"2026-12-10T00:33:04.170347+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"cadfaa85-003e-413a-9dc7-07f14b5c41f5","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"f2b5fcf2-4233-4371-ad5e-7391eabec8c4"},"entity_id":"66637425-417c-460d-bd81-c3477b266c83:17ce8ccc-5fdb-4e06-9ba2-56bf15089479","created_at":"2026-12-10T00:33:21.357079+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"2fb5bcc0-4ef6-47a0-9444-51f48e315a70","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"f2b5fcf2-4233-4371-ad5e-7391eabec8c4"},"entity_id":"66637425-417c-460d-bd81-c3477b266c83:828fc988-a252-443f-b485-7bc97719046b","created_at":"2026-12-10T00:34:53.39713+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"d44dc199-7e4f-4d0b-92fc-4c3f5cfc6a9e","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":5},"entity_id":"f4749dd9-8511-4d69-b95a-6188d90a9905","created_at":"2026-12-10T03:58:55.233028+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"542c4710-7124-40e3-8572-44f471c9983d","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"f4749dd9-8511-4d69-b95a-6188d90a9905"},"entity_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f:c59b9336-16cf-41e8-b249-eab503f1cd06","created_at":"2026-12-10T03:59:23.667632+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"66863044-f030-4c38-9c85-e60b72d6dd8f","action":"ACHIEVEMENT_REVOKED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"f4749dd9-8511-4d69-b95a-6188d90a9905"},"entity_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f:c59b9336-16cf-41e8-b249-eab503f1cd06","created_at":"2026-12-10T03:59:38.501627+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"61f86959-9b6f-4330-8cfb-a624b86553b8","action":"GAME_UPDATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"previousVersion":1,"participantCount":5},"entity_id":"f4749dd9-8511-4d69-b95a-6188d90a9905","created_at":"2026-12-10T04:00:08.268211+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"551d9542-6707-46f2-806a-e3a1a0d337c2","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"f4749dd9-8511-4d69-b95a-6188d90a9905"},"entity_id":"a8c1c096-3ada-4170-a95f-e2695310cda4:e7037f66-c37f-4bf8-9731-73186c7ba431","created_at":"2026-12-10T04:01:06.139025+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"12fcc1de-d1a2-4137-95a8-698070b14de4","action":"GAME_CREATED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"participantCount":5},"entity_id":"bd26d50a-afb3-4915-8faf-3826fbeef52a","created_at":"2026-12-10T04:56:17.1742+00:00","entity_type":"game","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"e52f6359-8529-4cbe-bf5a-520f164dde46","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"bd26d50a-afb3-4915-8faf-3826fbeef52a"},"entity_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff:d2cb6078-7c7a-475e-bd8d-df4b32e12a05","created_at":"2026-12-10T04:56:43.874292+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"619d61a1-f9bf-4a7d-bfbd-acc04c7cb1fd","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"bd26d50a-afb3-4915-8faf-3826fbeef52a"},"entity_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff:42df551f-eedb-4496-aef5-5b5937e16a15","created_at":"2026-12-10T04:57:02.47491+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"c5921f0f-74ff-412c-b5ac-f8f989df11c2","action":"ACHIEVEMENT_GRANTED","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{"gameId":"bd26d50a-afb3-4915-8faf-3826fbeef52a"},"entity_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff:b211840a-2a51-418d-88e9-d799cf930f7c","created_at":"2026-12-10T04:57:20.149666+00:00","entity_type":"achievement_grant","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"},
    {"id":"6018c1d4-b4b9-45d2-8580-6ac2fd8d45de","action":"MEMBER_CLAIM_EMAIL_SET","pod_id":"608865a0-80dc-4e5a-a4d6-49514bcba044","metadata":{},"entity_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","created_at":"2026-12-14T14:59:42.40921+00:00","entity_type":"player","actor_player_id":"66637425-417c-460d-bd81-c3477b266c83"}
  ],
  "source_game_ids": [
    "7affac41-5d60-4596-98fe-663d7352252a",
    "c03d3ac5-ef86-4d15-acf5-db41170f02e7",
    "1bbfe88c-d6f4-49f9-bc71-ea7b9886d81b",
    "5f8649c0-e2c1-41b1-b003-76ad4d152c7d",
    "89120d61-cb70-4fe2-a05f-f7a89370b053",
    "8ea649a7-42db-426d-9017-b38690d33fbe",
    "85f09ac7-4507-4034-a96a-ae8165c1c0a8",
    "28b24955-32b3-433a-8981-7261a8fec119",
    "8f694163-9b81-423e-8820-cf1d25c3e5e5",
    "228f7224-4b5f-4592-b245-ac722c60d34a",
    "33246bec-0343-4637-90c8-eaa1563c47b5",
    "ec25a63a-b0a5-460d-b255-920b2bce7e2b",
    "77362082-3d07-4d7b-ad53-8ffaca6f3daa",
    "db50c74e-4589-4803-95f7-8d04187f1058",
    "cbeffec9-99e5-444a-96b1-45baaaa21014",
    "1daa6939-9160-4449-b863-7e5c5f155bbd",
    "74a87404-f683-45b0-83bc-ef40179a2fa2",
    "c5a37936-2659-4fba-8db5-69a05e931c74",
    "f3f25645-74c8-40b1-9f36-33e4dd6a3481",
    "1571e40f-4456-4662-9b27-43f3109e3531",
    "2eccd74c-daea-467a-853e-b2088a35f086",
    "e364024d-3b72-454d-b615-83d50801cb7c",
    "3ec8e659-a5cc-449c-bc16-38cbfae69226",
    "1561b2bc-bf49-4ebf-8a3a-c01c8a4ba35b",
    "a1c1f1b3-733a-4f6f-9815-23de80435a74",
    "ec3e20cc-6fa7-4e5e-95c3-429f85662257",
    "df4ddf51-e5ea-41c2-888e-1efad892ce3a",
    "d896af42-e3f1-4d67-b976-ab2f85d18854",
    "129eef83-048e-4bb2-a601-209a7ce70c9a",
    "fa4f533e-12af-41f0-a9c3-49d241c7e1b9",
    "f4206c4e-a493-4830-8868-8e40e1e22ebd",
    "1a5ec7f1-831d-4e75-9723-c02377670b15",
    "5216c1e0-6379-4d5e-80f6-71fa803968a5",
    "85926a19-bb73-4d17-852d-fb834066f238",
    "f2b5fcf2-4233-4371-ad5e-7391eabec8c4",
    "f4749dd9-8511-4d69-b95a-6188d90a9905",
    "bd26d50a-afb3-4915-8faf-3826fbeef52a"
  ],
  "source_member_ids": [
    "0274335e-c251-4a9f-90a7-6450c99aa285",
    "66637425-417c-460d-bd81-c3477b266c83",
    "a3cf9612-540a-4e2c-86e9-afc38314e37f",
    "a8c1c096-3ada-4170-a95f-e2695310cda4",
    "b199cf48-8d93-482a-aade-f685f1093a61",
    "ea062c16-cae2-42da-a2ac-9dc58a54f2ff",
    "fbcb6372-899b-434c-b5f9-8adc587fa36d"
  ],
  "source_active_deck_ids": [
    "026be352-2b33-499a-b523-f10d995fc024",
    "0bfe1008-a924-4c16-a0f6-e1a048dd246a",
    "111d488a-8d34-49e3-9f91-0011604bb246",
    "1188db33-99a3-403b-90d7-4fc1772b1e9b",
    "13fe74ac-ee61-49bc-bba1-a33a9ca85d95",
    "194ebf2c-4a4f-4704-bfa1-24f701327e03",
    "1b200120-538b-4101-9ff1-50c71d40ddde",
    "20c51712-4488-4392-9d35-80d5e609bc78",
    "262866fa-c3bd-433a-9b5a-497e2b9e129f",
    "2690cef4-67f1-4c7a-826d-5be9d54b7fcd",
    "2cada767-2ded-487a-82ff-c45b36cc31b8",
    "2d574cbf-a2bd-4061-a809-6890f821a421",
    "313cd647-a866-4bb8-94bb-d311f6e81aa9",
    "35c2b75d-d0cb-4ee3-a134-151cf5f0d455",
    "373278c1-4df4-4823-aa3d-e3e7a82470b3",
    "3a62f3a9-7e68-48c5-8af8-95080e47fe42",
    "3ede7f82-ec4d-4bed-9510-1c9d83c07a0d",
    "44b84d63-22da-4cc2-9e55-87e4b6f68ccd",
    "44b97e09-3088-406b-b7b7-c8ddd736433b",
    "46b92e55-3268-4671-8c39-c718b7d69962",
    "46ba69d8-8b65-4d39-a9db-4e6abcb8c47b",
    "4a7d31a6-d8da-4fa0-86a2-5d97fec7121c",
    "552a3183-6468-47ab-9398-e9fdd52e2a82",
    "59e94f07-409f-4309-98ac-80f9e2e450f2",
    "5ea50a9e-96b2-43c6-980d-be1be6058cf5",
    "62bde2d9-1987-4fb5-871c-a41cb7286773",
    "64e304e4-9114-4478-a035-c8024009b7fc",
    "6644e446-4dbe-4405-bc4a-28898f6f5d97",
    "666407b8-3740-427c-b5ad-a2f7539a5913",
    "6751166d-cb63-4dc2-b02f-82f030198479",
    "6b36e859-f44a-4aeb-a3dd-d9539d002c11",
    "73383104-f3ed-4355-936f-6b628d458825",
    "7a1d649f-805c-4b72-b1ee-28aec11d6ce3",
    "7b185fb4-adb0-420e-9ea9-504e43557dc0",
    "86b2414d-7c0a-47cb-bf95-36fb4300054e",
    "95bce8c5-2b97-4b54-8cb6-06411259844d",
    "a4744aa8-95b4-491a-a6e0-50025458e6bd",
    "ab20340c-88c2-4d82-a929-7508d50cdbd7",
    "b519c4de-9d4e-45d7-8aa7-5bb1aa4478ab",
    "b6739a97-4979-429c-9c13-6984f548a6cb",
    "be1d10c6-5df1-4b51-9f5e-0477a86883ef",
    "bfa3f60e-66fb-41bc-91d5-00a00a40b848",
    "c825038c-0afc-4e99-91a7-4949d06dab31",
    "c98f2191-c778-471f-bb92-90f150ece1c2",
    "d297899d-a3c2-4058-8919-6d9e04d1d6bf",
    "dd0a6412-e4ec-4d73-adb6-3b5851ca70a4",
    "e1519b6f-a5a8-4738-aff6-d1fdd6cc6fa7",
    "e642c5e9-8507-49e6-9c5c-9767c7d971cb",
    "e8c163f9-b2cb-4c8a-be69-4e31b53ac80b",
    "eac1f5a4-2130-42e4-bdd6-3732656a67cc",
    "f62a0c7e-9570-4eb9-ae30-cf3f63b05585",
    "fc56eca2-8ab2-415e-a77d-a8f73e22d66c"
  ],
  "source_grant_keys": [
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"003d8a92-5bcc-4b51-adfe-84f95519fd91"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"0c067929-26a3-4848-947f-61680184ef45"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"0d9bbeb9-1802-4957-8654-31eadb9c9804"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"14567584-9303-4600-9c99-2cb488597005"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"16c83b57-db9f-4280-bc02-143ab68f4217"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"17ce8ccc-5fdb-4e06-9ba2-56bf15089479"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"2360db6f-d485-4cc5-91e5-8e156a34edba"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"447d1c81-0cd1-41dc-aa2f-0bcfc3eec635"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"828fc988-a252-443f-b485-7bc97719046b"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"947ed7fb-967b-4eca-8cab-732d20dd8ea8"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"c2c1dd04-9d0a-41cb-a93d-f6179ecc4eca"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"cf180a93-b2ed-47f6-90c5-34174f9118dd"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"d2cb6078-7c7a-475e-bd8d-df4b32e12a05"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"e233b5da-b29d-48a0-980a-e934b4bb4b83"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"e90acb24-7dc1-4f1a-b69d-d74900a4de1e"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"e9815aa2-ae5e-4064-a88c-42e286644f5e"},
    {"player_id":"66637425-417c-460d-bd81-c3477b266c83","achievement_id":"eea015ec-955a-4419-976c-3a4f0c0eed36"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"046f1fa8-f079-43e8-9443-7843f619940a"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"0c067929-26a3-4848-947f-61680184ef45"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"0d9bbeb9-1802-4957-8654-31eadb9c9804"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"0f96ccf1-72bf-4170-a81e-e568091ee37b"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"120d705e-ef6d-4111-a34e-b1337c24aec1"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"17ce8ccc-5fdb-4e06-9ba2-56bf15089479"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"1de5eace-5e7b-4659-8ade-f723a8c4306d"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"2562722c-e6db-43f6-a649-7838eb3b225e"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"2529a6a1-93bc-4d41-99ca-283b9d6594c4"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"42df551f-eedb-4496-aef5-5b5937e16a15"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"437dceab-5cb7-41b7-891c-1462daebe438"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"52530dbf-4616-4c68-9442-10787a5f4927"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"54226af1-5f74-433a-9c16-6be912d7c0e6"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"54d0ac4e-9e6d-4d12-999c-61333408a670"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"828fc988-a252-443f-b485-7bc97719046b"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"947ed7fb-967b-4eca-8cab-732d20dd8ea8"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"b211840a-2a51-418d-88e9-d799cf930f7c"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"b75e1ac7-89b2-4761-99fd-b84d5fd04d9c"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"be6077f6-eded-402f-9576-24a4fe637dbe"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"c2c1dd04-9d0a-41cb-a93d-f6179ecc4eca"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"c59b9336-16cf-41e8-b249-eab503f1cd06"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"cbf492cd-cb9d-42c4-9899-a95d87d9634b"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"ce319c0e-2654-4e0f-a874-25ac870bc6bd"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"cf180a93-b2ed-47f6-90c5-34174f9118dd"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"d2cb6078-7c7a-475e-bd8d-df4b32e12a05"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"e233b5da-b29d-48a0-980a-e934b4bb4b83"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"e7037f66-c37f-4bf8-9731-73186c7ba431"},
    {"player_id":"a3cf9612-540a-4e2c-86e9-afc38314e37f","achievement_id":"e90acb24-7dc1-4f1a-b69d-d74900a4de1e"},
    {"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","achievement_id":"00f2cd76-0254-4a2f-895f-0e37d60447ae"},
    {"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","achievement_id":"17ce8ccc-5fdb-4e06-9ba2-56bf15089479"},
    {"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","achievement_id":"54d0ac4e-9e6d-4d12-999c-61333408a670"},
    {"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","achievement_id":"9239e260-67d2-4bbd-a220-2b3171640a35"},
    {"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","achievement_id":"947ed7fb-967b-4eca-8cab-732d20dd8ea8"},
    {"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","achievement_id":"b75e1ac7-89b2-4761-99fd-b84d5fd04d9c"},
    {"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","achievement_id":"ce319c0e-2654-4e0f-a874-25ac870bc6bd"},
    {"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","achievement_id":"cf180a93-b2ed-47f6-90c5-34174f9118dd"},
    {"player_id":"a8c1c096-3ada-4170-a95f-e2695310cda4","achievement_id":"e7037f66-c37f-4bf8-9731-73186c7ba431"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"02a2b9a9-1ae2-4c19-96a1-b3ca3951d902"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"0d9bbeb9-1802-4957-8654-31eadb9c9804"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"0f96ccf1-72bf-4170-a81e-e568091ee37b"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"1417479b-3ec8-469d-b1d2-9af7858d477f"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"14567584-9303-4600-9c99-2cb488597005"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"15a06e25-499b-4ebb-b747-78db082c173f"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"16c83b57-db9f-4280-bc02-143ab68f4217"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"17ce8ccc-5fdb-4e06-9ba2-56bf15089479"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"1de5eace-5e7b-4659-8ade-f723a8c4306d"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"437dceab-5cb7-41b7-891c-1462daebe438"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"447d1c81-0cd1-41dc-aa2f-0bcfc3eec635"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"53b595e1-c752-45e9-baa5-6446d2874cec"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"54226af1-5f74-433a-9c16-6be912d7c0e6"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"54d0ac4e-9e6d-4d12-999c-61333408a670"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"947ed7fb-967b-4eca-8cab-732d20dd8ea8"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"b75e1ac7-89b2-4761-99fd-b84d5fd04d9c"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"be6077f6-eded-402f-9576-24a4fe637dbe"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"c2c1dd04-9d0a-41cb-a93d-f6179ecc4eca"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"c59b9336-16cf-41e8-b249-eab503f1cd06"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"ce319c0e-2654-4e0f-a874-25ac870bc6bd"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"cf180a93-b2ed-47f6-90c5-34174f9118dd"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"d2cb6078-7c7a-475e-bd8d-df4b32e12a05"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"e7037f66-c37f-4bf8-9731-73186c7ba431"},
    {"player_id":"b199cf48-8d93-482a-aade-f685f1093a61","achievement_id":"e90acb24-7dc1-4f1a-b69d-d74900a4de1e"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"0d9bbeb9-1802-4957-8654-31eadb9c9804"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"0f96ccf1-72bf-4170-a81e-e568091ee37b"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"1417479b-3ec8-469d-b1d2-9af7858d477f"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"14567584-9303-4600-9c99-2cb488597005"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"17ce8ccc-5fdb-4e06-9ba2-56bf15089479"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"42df551f-eedb-4496-aef5-5b5937e16a15"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"447d1c81-0cd1-41dc-aa2f-0bcfc3eec635"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"7459a124-499b-487a-aae2-72ee9dea63fd"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"828fc988-a252-443f-b485-7bc97719046b"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"82aa3efa-d6b1-4d19-ab76-fcfba0ae5786"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"947ed7fb-967b-4eca-8cab-732d20dd8ea8"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"b211840a-2a51-418d-88e9-d799cf930f7c"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"b75e1ac7-89b2-4761-99fd-b84d5fd04d9c"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"c2c1dd04-9d0a-41cb-a93d-f6179ecc4eca"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"c59b9336-16cf-41e8-b249-eab503f1cd06"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"ce319c0e-2654-4e0f-a874-25ac870bc6bd"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"cf180a93-b2ed-47f6-90c5-34174f9118dd"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"d2cb6078-7c7a-475e-bd8d-df4b32e12a05"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"e05134a3-4930-482c-a2e9-afa780646088"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"e7037f66-c37f-4bf8-9731-73186c7ba431"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"e90acb24-7dc1-4f1a-b69d-d74900a4de1e"},
    {"player_id":"ea062c16-cae2-42da-a2ac-9dc58a54f2ff","achievement_id":"f233eaf7-c38d-4947-98c2-0bcc63ee0a88"}
  ]
}
$chili_pipis_delta$::jsonb;
  pod_id_to_fix uuid := (delta->>'pod_id')::uuid;
  auth_id text := delta->>'production_auth_user_id';
  owner_id uuid;
  retired_game app.games;
  retired_deck app.decks;
  retired_membership app.pod_memberships;
  retired_player app.players;
  existing_id uuid;
  mapping record;
  change jsonb;
  current_row jsonb;
  patched_row jsonb;
  rule jsonb;
  recorded_conditions jsonb;
  active_source_games integer;
  active_source_members integer;
  active_source_decks integer;
  source_grants integer;
BEGIN
  IF current_setting('neon.branch_id', true) IN (delta->>'old_branch', delta->>'source_branch') THEN
    RAISE EXCEPTION 'This is a Develop source branch. Select the Production Neon database.';
  END IF;

  LOCK TABLE app.players, private.player_claim_emails, private.app_superuser, app.pods, app.pod_memberships,
    app.decks, app.games, app.game_participants, app.achievement_categories, app.achievements,
    app.game_modes, app.achievement_automation_rules, app.game_mode_win_achievement_rules,
    app.achievement_game_fact_rules, app.achievement_game_fact_conditions,
    app.game_achievement_rule_snapshots, app.pod_player_achievements,
    app.automatic_achievement_suppressions, app.audit_events IN SHARE ROW EXCLUSIVE MODE;

  SELECT p.id INTO owner_id FROM app.players p
  JOIN private.app_superuser s ON s.auth_user_id = p.auth_user_id
  JOIN private.player_claim_emails c ON c.player_id = p.id AND c.claimed_at IS NOT NULL
  JOIN neon_auth."user" u ON u.id::text = p.auth_user_id AND u."emailVerified"
  WHERE p.auth_user_id = auth_id AND p.archived_at IS NULL AND c.email_normalized = lower(btrim(u.email))
    AND encode(sha256(convert_to(c.email_normalized, 'UTF8')), 'hex') = delta->>'owner_email_sha256'
    AND EXISTS (SELECT 1 FROM neon_auth.account a WHERE a."userId" = u.id AND a."providerId" = 'google');
  IF owner_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM app.pod_memberships WHERE pod_id = pod_id_to_fix AND player_id = owner_id
      AND role = 'ADMIN' AND status = 'ACTIVE' AND archived_at IS NULL
  ) THEN
    RAISE EXCEPTION 'The expected Production Superadmin and Chili Pipis admin were not found.';
  END IF;

  -- The first import preserves any Production player and achievement IDs it matches.
  delta := replace(delta::text, to_json(delta->>'owner_player_id')::text, to_json(owner_id::text)::text)::jsonb;
  FOR mapping IN
    SELECT source.value->>'id' AS source_id, a.id::text AS target_id
    FROM jsonb_array_elements(delta->'shared_achievement_ids') source
    JOIN app.achievements a ON a.code = source.value->>'code'
    WHERE a.id::text <> source.value->>'id'
  LOOP
    delta := replace(delta::text, to_json(mapping.source_id)::text, to_json(mapping.target_id)::text)::jsonb;
  END LOOP;

  retired_game := jsonb_populate_record(NULL::app.games, delta->'retired_game');
  retired_deck := jsonb_populate_record(NULL::app.decks, delta->'retired_deck');
  retired_membership := jsonb_populate_record(NULL::app.pod_memberships, delta->'retired_membership');
  retired_player := jsonb_populate_record(NULL::app.players, delta->'retired_player');

  IF NOT EXISTS (SELECT 1 FROM app.games g WHERE g IS NOT DISTINCT FROM retired_game)
    OR NOT EXISTS (SELECT 1 FROM app.decks d WHERE d IS NOT DISTINCT FROM retired_deck)
    OR NOT EXISTS (SELECT 1 FROM app.pod_memberships m WHERE m IS NOT DISTINCT FROM retired_membership)
    OR NOT EXISTS (SELECT 1 FROM app.players p WHERE p IS NOT DISTINCT FROM retired_player) THEN
    RAISE EXCEPTION 'The old game, deck, membership or player differs from the original import or was already archived.';
  END IF;

  IF EXISTS (SELECT * FROM app.game_participants WHERE game_id = retired_game.id
    EXCEPT SELECT * FROM jsonb_populate_recordset(NULL::app.game_participants, delta->'retired_participants'))
    OR EXISTS (SELECT * FROM jsonb_populate_recordset(NULL::app.game_participants, delta->'retired_participants')
      EXCEPT SELECT * FROM app.game_participants WHERE game_id = retired_game.id)
    OR EXISTS (SELECT 1 FROM app.pod_player_achievements WHERE game_id = retired_game.id)
    OR EXISTS (SELECT 1 FROM app.game_achievement_rule_snapshots WHERE game_id = retired_game.id) THEN
    RAISE EXCEPTION 'Production added or changed participants, grants or rule snapshots on the game absent from Preview.';
  END IF;

  IF EXISTS (SELECT 1 FROM private.player_claim_emails WHERE player_id = retired_player.id)
    OR EXISTS (SELECT 1 FROM app.pod_memberships WHERE player_id = retired_player.id AND pod_id <> pod_id_to_fix
      AND status = 'ACTIVE' AND archived_at IS NULL)
    OR EXISTS (SELECT 1 FROM app.decks WHERE owner_player_id = retired_player.id AND id <> retired_deck.id AND archived_at IS NULL)
    OR EXISTS (SELECT 1 FROM app.game_participants p JOIN app.games g ON g.id = p.game_id
      WHERE g.id <> retired_game.id AND g.archived_at IS NULL AND (p.deck_id = retired_deck.id OR p.player_id = retired_player.id)) THEN
    RAISE EXCEPTION 'The old player or deck is now used by other Production data.';
  END IF;

  -- Retain the extra game and its relationships as archived history.
  UPDATE app.games SET archived_at = now(), updated_at = now(), updated_by_player_id = owner_id, version = version + 1
    WHERE id = retired_game.id;
  UPDATE app.decks SET archived_at = now(), updated_at = now(), version = version + 1 WHERE id = retired_deck.id;
  UPDATE app.pod_memberships SET status = 'ARCHIVED', archived_at = now(), updated_at = now(), version = version + 1
    WHERE pod_id = pod_id_to_fix AND player_id = retired_player.id;
  UPDATE app.players SET archived_at = now(), updated_at = now(), version = version + 1 WHERE id = retired_player.id;

  INSERT INTO app.players SELECT * FROM jsonb_populate_recordset(NULL::app.players, delta->'new_players');
  FOR change IN SELECT value FROM jsonb_array_elements(delta->'player_changes') LOOP
    existing_id := (change->>'id')::uuid;
    SELECT to_jsonb(p) INTO current_row FROM app.players p WHERE id = existing_id;
    IF current_row->>'auth_user_id' IS NULL THEN
      patched_row := pg_temp.chili_apply_change(change, current_row, 'player ' || existing_id);
      UPDATE app.players SET display_name = patched_row->>'display_name',
        theme_preference = (patched_row->>'theme_preference')::app.theme_preference,
        updated_at = now(), version = version + 1 WHERE id = existing_id AND patched_row IS DISTINCT FROM current_row;
    END IF;
  END LOOP;

  SELECT to_jsonb(p) INTO current_row FROM app.pods p WHERE id = pod_id_to_fix;
  patched_row := pg_temp.chili_apply_change(delta->'pod_change', current_row, 'Chili Pipis');
  UPDATE app.pods SET monarchy_bandit_rule_default = (patched_row->>'monarchy_bandit_rule_default')::app.monarchy_bandit_rule,
    updated_at = now(), version = version + 1 WHERE id = pod_id_to_fix AND patched_row IS DISTINCT FROM current_row;

  INSERT INTO app.pod_memberships
    SELECT * FROM jsonb_populate_recordset(NULL::app.pod_memberships, delta->'new_memberships');
  FOR change IN SELECT value FROM jsonb_array_elements(delta->'deck_changes') LOOP
    existing_id := (change->>'id')::uuid;
    SELECT to_jsonb(d) INTO current_row FROM app.decks d WHERE id = existing_id;
    patched_row := pg_temp.chili_apply_change(change, current_row, 'deck ' || existing_id);
    UPDATE app.decks d SET power_level = source.power_level, commander_cmc = source.commander_cmc,
      color_identity = source.color_identity, updated_at = now(), version = d.version + 1
    FROM jsonb_populate_record(NULL::app.decks, patched_row) source
    WHERE d.id = existing_id AND patched_row IS DISTINCT FROM current_row;
  END LOOP;
  INSERT INTO app.decks SELECT * FROM jsonb_populate_recordset(NULL::app.decks, delta->'new_decks');

  INSERT INTO app.achievement_categories
    SELECT * FROM jsonb_populate_recordset(NULL::app.achievement_categories, delta->'new_categories');
  FOR change IN SELECT value FROM jsonb_array_elements(delta->'category_changes') LOOP
    SELECT to_jsonb(c) INTO current_row FROM app.achievement_categories c WHERE lower(name) = change->>'key';
    patched_row := pg_temp.chili_apply_change(change, current_row, 'achievement category ' || (change->>'key'));
    UPDATE app.achievement_categories SET name = patched_row->>'name', display_order = (patched_row->>'display_order')::int,
      updated_at = now(), version = version + 1
    WHERE id = (current_row->>'id')::uuid AND patched_row IS DISTINCT FROM current_row;
  END LOOP;

  INSERT INTO app.achievements SELECT * FROM jsonb_populate_recordset(NULL::app.achievements, delta->'new_achievements');
  FOR change IN SELECT value FROM jsonb_array_elements(delta->'achievement_changes') LOOP
    SELECT to_jsonb(a) INTO current_row FROM app.achievements a WHERE code = change->>'key';
    patched_row := pg_temp.chili_apply_change(change, current_row, 'achievement ' || (change->>'key'));
    UPDATE app.achievements a SET name = source.name, description = source.description, category = source.category,
      display_order = source.display_order, archived_at = source.archived_at, updated_at = now(), version = a.version + 1
    FROM jsonb_populate_record(NULL::app.achievements, patched_row) source
    WHERE a.id = (current_row->>'id')::uuid AND patched_row IS DISTINCT FROM current_row;
  END LOOP;

  FOR rule IN SELECT value FROM jsonb_array_elements(delta->'retired_fact_rules') LOOP
    existing_id := (rule->'parent'->>'id')::uuid;
    SELECT coalesce(jsonb_agg(to_jsonb(c) ORDER BY c.display_order), '[]') INTO recorded_conditions
      FROM app.achievement_game_fact_conditions c WHERE c.rule_id = existing_id;
    IF NOT EXISTS (SELECT 1 FROM app.achievement_automation_rules a
        WHERE a IS NOT DISTINCT FROM jsonb_populate_record(NULL::app.achievement_automation_rules, rule->'parent'))
      OR NOT EXISTS (SELECT 1 FROM app.achievement_game_fact_rules f
        WHERE f IS NOT DISTINCT FROM jsonb_populate_record(NULL::app.achievement_game_fact_rules, rule->'detail'))
      OR recorded_conditions IS DISTINCT FROM rule->'conditions' THEN
      RAISE EXCEPTION 'Production changed a configurable achievement rule that Preview replaced.';
    END IF;
    UPDATE app.achievement_automation_rules SET archived_at = now(), updated_at = now(), version = version + 1
      WHERE id = existing_id;
  END LOOP;

  IF EXISTS (
    SELECT 1 FROM jsonb_populate_recordset(NULL::app.achievement_automation_rules, delta->'new_automation_rules') p
    JOIN jsonb_populate_recordset(NULL::app.achievement_game_fact_rules, delta->'new_fact_rules') f ON f.rule_id = p.id
    JOIN app.achievement_automation_rules other ON other.achievement_id = p.achievement_id AND other.archived_at IS NULL
    JOIN app.achievement_game_fact_rules existing ON existing.rule_id = other.id AND existing.display_order = f.display_order
  ) THEN
    RAISE EXCEPTION 'An active Production configurable rule occupies a slot needed by Preview.';
  END IF;

  INSERT INTO app.achievement_automation_rules
    SELECT * FROM jsonb_populate_recordset(NULL::app.achievement_automation_rules, delta->'new_automation_rules');
  INSERT INTO app.game_mode_win_achievement_rules
    SELECT * FROM jsonb_populate_recordset(NULL::app.game_mode_win_achievement_rules, delta->'new_mode_rules');
  INSERT INTO app.achievement_game_fact_rules
    SELECT * FROM jsonb_populate_recordset(NULL::app.achievement_game_fact_rules, delta->'new_fact_rules');
  INSERT INTO app.achievement_game_fact_conditions
    SELECT * FROM jsonb_populate_recordset(NULL::app.achievement_game_fact_conditions, delta->'new_conditions');

  INSERT INTO app.games SELECT * FROM jsonb_populate_recordset(NULL::app.games, delta->'new_games');
  INSERT INTO app.game_participants
    SELECT * FROM jsonb_populate_recordset(NULL::app.game_participants, delta->'new_participants');
  INSERT INTO app.pod_player_achievements
    SELECT * FROM jsonb_populate_recordset(NULL::app.pod_player_achievements, delta->'new_grants');
  INSERT INTO app.automatic_achievement_suppressions
    SELECT * FROM jsonb_populate_recordset(NULL::app.automatic_achievement_suppressions, delta->'new_suppressions');
  INSERT INTO app.audit_events SELECT * FROM jsonb_populate_recordset(NULL::app.audit_events, delta->'new_audit_events');

  SELECT count(*) INTO active_source_games FROM app.games g
    JOIN jsonb_array_elements_text(delta->'source_game_ids') s ON g.id = s.value::uuid
    WHERE g.pod_id = pod_id_to_fix AND g.archived_at IS NULL;
  SELECT count(*) INTO active_source_members FROM app.pod_memberships m
    JOIN jsonb_array_elements_text(delta->'source_member_ids') s ON m.player_id = s.value::uuid
    WHERE m.pod_id = pod_id_to_fix AND m.status = 'ACTIVE' AND m.archived_at IS NULL;
  SELECT count(*) INTO active_source_decks FROM app.decks d
    JOIN jsonb_array_elements_text(delta->'source_active_deck_ids') s ON d.id = s.value::uuid
    WHERE d.archived_at IS NULL;
  SELECT count(*) INTO source_grants FROM app.pod_player_achievements a
    JOIN jsonb_to_recordset(delta->'source_grant_keys') s(player_id uuid, achievement_id uuid)
      ON a.player_id = s.player_id AND a.achievement_id = s.achievement_id WHERE a.pod_id = pod_id_to_fix;

  IF active_source_games <> 37 OR active_source_members <> jsonb_array_length(delta->'source_member_ids')
    OR active_source_decks <> jsonb_array_length(delta->'source_active_deck_ids')
    OR source_grants <> jsonb_array_length(delta->'source_grant_keys') THEN
    RAISE EXCEPTION 'Production is missing one or more expected Preview games, memberships, decks or grants.';
  END IF;

  INSERT INTO chili_pipis_correction_report VALUES (jsonb_build_object(
    'pod', 'Chili Pipis', 'preview_games_active', active_source_games,
    'production_pod_games_active', (SELECT count(*) FROM app.games WHERE pod_id = pod_id_to_fix AND archived_at IS NULL),
    'games_added', jsonb_array_length(delta->'new_games'), 'old_imported_games_archived', 1,
    'preview_memberships_active', active_source_members, 'preview_decks_active', active_source_decks,
    'preview_grant_records', source_grants, 'grants_added', jsonb_array_length(delta->'new_grants'),
    'preview_achievement_entries', jsonb_array_length(delta->'shared_achievement_ids') + jsonb_array_length(delta->'new_achievements'),
    'automatic_rules_added', jsonb_array_length(delta->'new_automation_rules'),
    'old_fact_rules_archived', jsonb_array_length(delta->'retired_fact_rules'),
    'owner_is_pod_admin_and_app_superadmin', true
  ));
END;
$correct_chili_pipis$;

SELECT jsonb_pretty(report) AS correction_report FROM chili_pipis_correction_report;
DROP FUNCTION pg_temp.chili_apply_change(jsonb, jsonb, text);
ROLLBACK;
