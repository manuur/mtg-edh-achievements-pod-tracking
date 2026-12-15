# Pre-merge checklist for game modes and automatic achievements

Compared `feature/game-modes-and-automatic-achievements` at `c52c58c` with `develop` at `b2c23c0`. Use deployed `develop` for the mobile baseline and a disposable preview for all test writes. Achievement and mode edits affect every POD in a database.

**Local results at this revision.** All 166 existing tests, lint, type checking, `db:check` and the production build passed. An in-memory rehearsal preserved synthetic records created before migration `0008`, including a win, a draw, an archived win and manual grants. The deployed mobile flow and Chili Pipis data still need verification.

## Start with these two reproduced issues

- [ ] **Game date and notes reset.** On **Result**, enter last weekend’s date and a note. Go back to **Table**, then choose **Record result** again. Both edits should survive. A local component test saw the original date and empty notes. Repeat after a validation error. [Game form](../src/components/forms/game-form.tsx)
- [ ] **Removing a player can erase manual award history.** In a throwaway three-player game, give C two manual achievements and revoke one. Change the winner from A to B while keeping C. Both records should survive. Then remove C and save. A database test lost both records at this step. Decide how to handle the linked awards before allowing this edit, for example by blocking the save until the evidence is resolved. The deletion behavior predates this branch. [Grant relationship](../drizzle/0004_achievement_game_evidence.sql) · [Game update](../drizzle/0013_configurable_achievement_rules.sql)

## Protect Chili Pipis before merging

- [ ] Identify the long-lived Neon branch behind deployed `develop` by opening a known Chili Pipis weekend game. Save a recovery point and create a disposable copy of that branch. The default feature preview can have different data. [Environment map](setup-guide.md)
- [ ] Record the POD ID, timezone, memberships and roles, decks, game IDs including archived games, participants, winners, draws, dates, notes, grants and revocations. Save the all-time rankings and open a few known games for comparison.
- [ ] Verify the preview app, Auth, Data API, migration connection and verification connection all target the copy. Preview builds can migrate automatically. The runner prioritizes `DATABASE_MIGRATION_URL`, while verification uses `DATABASE_URL`. [Preview build](../scripts/vercel-build.ts) · [Migration runner](../scripts/migrate.ts)
- [ ] On the copy, apply pending migrations `0008`–`0013` once, in order, using `corepack pnpm db:migrate` if the preview has yet to run them. Run `corepack pnpm db:verify`. A second migration run should apply zero changes. Keep the existing data throughout. [Runbook](runbook.md)
- [ ] Sign in through the preview. Compare the baseline before adding test records. Old games should show Free-for-all with their original winner or a draw. Check deck snapshots, manual grantors, linked games, revocations and archived records. Expect zero retroactive awards. Category names differing only by case can merge.

## Set up a test POD and the catalogs

- [ ] Start with six active players A–F and one deck each. Add G and H to test eight-player games. Include a Superadmin, a regular POD Admin, an Editor and a Guest. Add a second test POD with at least one shared player for isolation checks.
- [ ] Only the **Superadmin** can open or change `/admin/achievements` and `/admin/game-modes`. Check direct URLs and API permissions too. Editors can record games and grant achievements. POD Admins can also archive games. Guests can manage their own decks. A non-member cannot read the POD.
- [ ] In **Achievements**, choose **＋ New category…**. The required name field appears below the dropdown and hides when an existing category is selected. Create two categories and several achievements. A case variant should reuse the existing category.
- [ ] Drag whole categories, then reorder achievements within one category. Repeat with touch and with Space → arrow keys → Space. Refresh and check the POD matrix and category filter. Move an achievement to another category using **Edit**. It should appear last there.
- [ ] From a long list, edit an achievement and a game mode. Each editor should scroll into view, focus **Name** and load the selected record. Try Cancel, switching records and reduced motion. Check other edit screens if you expect this behavior everywhere.
- [ ] Archive and restore an unmapped achievement. Preview and import a [CSV](achievement-import-template.csv) with existing and new categories. Imported achievements should start with automatic granting off.
- [ ] Create a custom mode for 3–5 players. Edit its name, description and winning criteria. Reject duplicate names, reversed ranges and limits outside 2–8. Built-in limits and winner rules should be locked. Archive the custom mode after recording a game. History should remain readable, and restoring it should make it selectable again.
- [ ] Before setup, verify that Archenemy and Monarchy show **Achievement setup required**. Assign distinct active achievements to Archenemy and Hero, then to King, Kingsguard, Traitor and Bandit. Check that missing or repeated assignments are rejected. Other modes support one optional win achievement.
- [ ] Replace a mapping from **Achievements**, cancel once, then confirm. Verify it in **Game modes**. Archiving or deleting an achievement linked to an active mode should be blocked. In two tabs, try conflicting edits to a mapping and a catalog order. The stale save should fail visibly and preserve the first save.

## Record and reopen each mode

- [ ] **Mode → Table → Result** starts on Free-for-all and shows descriptions and player limits. Require unique active players with their own decks. Try one too few and one too many. Go back and change mode, seating or roles. The form should clear incompatible selections.
- [ ] **Free-for-all** accepts 2–8 players and one winner.
- [ ] **Pentagon** requires five clockwise seats. Seat 1 wins against seats 3 and 4. Seats 2 and 5 are allies. Reorder seats using drag and arrows and verify the displayed opponents change.
- [ ] **Asterisk** requires six seats. The teams are 1+4, 2+5 and 3+6. Pick a pair and verify both winners after saving. The description should explain that teammates sit opposite each other, cannot attack each other and are excluded from opponent counts.
- [ ] **Archenemy** accepts 3–8 players. Save one solo Archenemy win and one win by all Heroes together. Each winner should earn only the appropriate role award.
- [ ] **Monarchy** requires six players with one King, one Kingsguard, one Traitor and three Bandits. Try two Kings or a missing role. Verify roles are entered after play and visible to POD members once saved.
- [ ] Record King alone, King with Kingsguard and Traitor alone. Kingsguard alone and mixed factions should be impossible. Try all three Bandits winning, then only selected survivors. Require at least one survivor for a Bandit win. The last saved Bandit rule should default only in that POD.
- [ ] **Custom mode** honors its limits and all three criteria. Test exactly one, two or more, and one or more winners. One winner should fail under the two-or-more rule.
- [ ] **Draw in every mode**, including custom. Select a winner first, then switch to Draw. Reopen each game and verify zero winners, zero automatic grants and the correct table, roles, date and notes.

## Exercise automatic achievements

- [ ] Create and edit decks from **Decks** and add one inline from **Missing a deck?**. Test CMC blank, 0 and 3, reject negative and fractional values. Save Unknown, Colorless and red/green separately. Verify Partner commanders, Companion and Background persist.
- [ ] Create a fresh achievement with **Automatic granting** enabled. Use **Add AND condition** and **Add OR rule** to build **(Free-for-all AND 4 players AND commander CMC = 3) OR Colorless**. Save, reopen and compare the preview. Rules evaluate each winner independently. Use fresh recipients or inspect the linked game so earlier awards cannot hide a failure.

| Test game | Expected for this achievement |
| --- | --- |
| 3-player Free-for-all, red/green CMC 3 winner | No award |
| 4-player Free-for-all, red/green CMC 3 winner | One award |
| 4-player Free-for-all, CMC 4 with Unknown identity | No award |
| Asterisk winning pair, one Colorless CMC 4 and one red/green CMC 3 | Only the Colorless winner earns it |
| Qualifying deck loses, or the game ends in a draw | No award for that deck’s player |

- [ ] Try a power range of 6.70–6.79. Both endpoints should match, 6.69 and 6.80 should fail. Check a deck trait, seat, role and Bandit-rule condition. Disable automation and verify a new win leaves the achievement manual.
- [ ] Map a separate achievement to a mode. Qualify through both a mapping and a rule, then win again. Expect one grant per player, POD and achievement. Look for **Auto** on the game and **Automatically awarded** with the game’s local date in the matrix. Repeat in the second POD for independent credit.
- [ ] Backdate a second qualifying game. The award should move to the earliest qualifying game. Correct its winner or change it to a draw. Credit should fall back to the remaining eligible game. Archive that game and restore it to check removal and reinstatement.
- [ ] Change a deck and rule after recording. Correct the game with the same deck and check it uses the saved values and original rules. Swap decks to capture new values. A mode correction should re-evaluate saved conditions and drop the previous mode’s award when it no longer qualifies.
- [ ] Manually grant an achievement, then record a qualifying win. Check the original grantor and evidence. Explicitly revoke an automatic award and win again. The staff revocation should persist.

## Verify scores and mobile use

- [ ] Isolate two Asterisk games with identical seats in a fresh POD or date range. Record a 1+4 win and a draw. Expect **2 games**, **1 win, 1 draw and 50%** for each winning player and deck, and **4 opponents** per player. Check game history, detail, player, deck and POD metrics. Win-rate rankings require three appearances.
- [ ] Verify opponent counts exclude Pentagon neighbors, fellow Heroes, the King’s Kingsguard and fellow Bandits. Check that edits, archive and restore adjust totals exactly once.
- [ ] On the same phone, compare deployed `develop` and the feature preview in portrait and landscape. Check long POD names, timezone, all four leaderboard tabs, the matrix and game details. The page should fit the viewport and the bottom bar and keyboard should leave Save reachable.
- [ ] On a narrow screen, use **POD section** and verify **Games** stays selected on new, detail and edit screens. Only POD Admins see Settings. Check touch sorting and record a full game. On desktop, verify the horizontal tabs.
- [ ] As Superadmin, try to reach **Game modes** through mobile navigation. The current **Admin** link opens Users and the direct Game modes link appears in the desktop sidebar. Check discoverability before using `/admin/game-modes` directly.

Before merging, confirm the final revision passes `corepack pnpm check`, the populated-copy comparison and a signed-in preview save through the Neon Data API. Have the intended role mappings ready to configure in `develop` after deployment.
