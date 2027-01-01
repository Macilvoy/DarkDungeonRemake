# Progress — 2027-01-01

## 2027-01-01 — mixed enemy encounters
- Generated and saved two-enemy formations, separate actor anatomy/status/stamina/turns, selectable targets, normalized passive recovery, independent enemy responses, ambush turns, promotion after kills, and per-foe effects. Hero death stops all further responses; the tile isn't cleared or loot rolled until all enemies fall. Existing single-enemy saves use their original representation.
- Exploration shows both silhouettes in lit tiles; combat shows both creatures with separate HP bars, selection indicator, target detail, and sequential attack feedback. Updated native fixture exercises two foes and cycles the selected enemy. Eight local suites pass. PR #8 merged as 0bba9a1 after Lua 5.1 CI 53063230711 and native mixed-enemy Defold smoke 53063230698 passed; target-device acceptance remains open. A local 750-layout generation sample yielded encounter group rates of 12.6% (F), 25.9% (C), and 39.7% (S), close to the provisional configuration. Provisional group frequency and stats, party initiative and multiplayer remain open.

## 2027-01-01 — combat tactics and extraction/inventory hardening
- Enemy stamina-aware telegraphs, limb-sensitive heavy attacks, and situational defensive brace. Persistent temporary combat effects from meditate, terror/hex, shield bash, and brace. Hit/miss/critical/poison feedback and visible effect turns; advanced skill weapon requirements with starter actions still available unarmed.
- Cleared stale breakdown and damage notices on extraction; mandatory overflow inventory handles old coin stacks and reopening a saved full pack. Regression tests exercise a real chest drop, disabled Take, discard, save rollback, and separate death result. The previous user-requested HP/Mind/stamina restoration, hunger/bleed/poison reset and reduced stamina recovery remain intact.
- All eight local regression suites passed with `luatex --luaonly tests/run.lua`. PR #7 merged as e9f6a9a after Lua 5.1 CI 53062349509 and native smoke 53062349575 passed. New combat tuning is provisional; target-device playtest remains open. Multi-enemy/party turns and town events are not implemented in this slice. A subsequent regression ensures hit/critical/poison feedback is reset per action.

## 2027-01-01 — projected dungeon and combat visuals
- Procedural textured first-person corridors for all four biomes; tile-space perspective, depth fog, torch visibility, stop-at-junction/door/exit rules, camera travel and darkness eye markers. Original class-specific rear heroes, enemy/prop sprites, and status icon atlas.
- Class and enemy silhouettes now appear separately in fight scenes with attack, reaction, evasion and defeat feedback. New condition reveal and persistent acquisition history; separate paginated results and loot. All eight Lua suites pass locally. Native Defold 1.14.2 Linux portrait smoke passed (run 53049543994); real screenshot inspection covers exploration before/after a step, combat entry, and completed Guard turn. Lua 5.1 CI run 53049543916 also passed. PR #6 merged as d2d9d34. Device and full menu acceptance remain open.
- Art remains original low-poly placeholder work. Free-turn branching geometry, backtracking, richer rooms, rigged art, sound, party presentation and device polish remain.

## 2026-12-31 — solo turn resolution
- Persisted solo initiative ledger with hero/enemy completed counts and next actor. Enemy ambushes now use the same normal turn resolver as later responses, including dodge, intent, limb damage, stamina and critical-state handling. Recover stamina after each actor turn, rather than only after the whole round. Added compact turn and combat-outcome feedback.
- Regression suite covers opening enemy initiative, dodge, exhaustion, turn ownership and failed save rollback. All eight Lua suites pass locally under luatex. Multi-enemy and party initiative, visual animation and device checks remain outstanding.
- Critical health PR #4 merged as cd02cc2 after Lua 5.1 CI run 53044768671 passed.

## 2026-12-31 — critical health and death resistance
- Centralized all positive adventurer damage: first hit to zero leaves a living critical hero, subsequent damage at zero tests derived death resistance (95% cap); only a failed deathblow creates the memorial and permadeath result. Healing above zero resets the critical state. Simultaneous periodic effects count as one damage event. No save migration.
- Added critical HP indicators and entry/resistance feedback. Local regressions cover bleeding, combined starvation/poison, enemy strikes, surprise, events, healing, failed saves, memorial, and critical retreat UI. All eight suites passed under luatex. Native visual acceptance and numerical balance not verified.
- Previous retreat/action-availability PR #3 merged into main as 9c559d6 after Lua 5.1 CI run 53044407452 passed.

## 2026-12-31 — retreat, extraction and action availability
- Added confirmed retreat from exploration/events and stamina-based combat escape with a normal enemy response on failure. A distinct result awards collected cargo, remaining supplies and earned XP, halves earned gold, and grants no objective reward or completion credit. Save failures roll back rewards, RNG and state. Pending loot still requires a decision.
- Combat action buttons now use the same affordability/body-part checks as the simulation; obsolete ordinary cooldowns no longer disable them. Fresh offers contain 2–3 unique biomes. No save migration required.
- Escape balance and immediate extraction are provisional solo rules. Real backtracking, cooperative decisions, deathblow and explicit initiative still need implementation. Local all-eight-suite regression including GUI mock passes; native visuals not verified.

## 2026-12-31 — combat stability continuation
- Corrected zero-Mind refusal and last-Mind skill execution, removed unintended catch-breath bonus on interrupted actions, and reset the combat inventory on leaving combat. Empty medical supplies no longer present an active use button; exploration healing clears stale damage feedback.
- Added regressions for refusal, last-Mind casting, medical supply turn consumption and unavailable supplies. `luatex --luaonly tests/run.lua` passed all eight suites and GitHub Actions run 53031595328 passed Lua 5.1. Defold build and real visual testing remain to be verified. The broader overhaul remains in progress.
- Pending ground loot now requires an explicit take or leave decision before movement. Save failure retains it; the source English catalog and generated Lua include the new messages. Local regression tests pass; in-engine visual testing remains outstanding.

User reports local Defold 1.14.2 project launches with SDF font. Character generation test: 10,000 generated, 0..6 conditions counts 11/89/389/1492/3490/2982/1547, all assertions passed. User confirmed selector class/conditions, swipe, moving container, stationary background/button, short swipe reset and restart persistence. Actual code not yet uploaded or independently inspected. Naming prompt, hub transition, shared screen manager, hub, town, combat and multiplayer not implemented/verified. Empty hub resources were instructed but creation not confirmed. Next: upload local project, inspect tree, implement naming. No runtime tests performed by documentation author.

## Update
Naming and browser keyboard confirmed working by user. Refuge GUI, persistent active character, town building navigation, roster and expedition mode selector implemented. Building services, dungeon selection and multiplayer remain placeholders. Runtime verification pending. Dynamic GUI uses existing SDF font and placeholder art.

## 2026-12-31 — expedition visual prototype
- Replaced the repeated rectangle corridor with two first-person stone corridor views; tapping the scene or Advance plays a short zoom, then calls the existing transactional advance action once.
- Replaced the enemy placeholder box with a rear-view combat mockup. Health/mind meters, objective, contextual actions, target selector, skill buttons, wounds and pack controls have separate areas; no gameplay or save schema changes.
- The two corridor views and one generic combat image are shared temporary art for every biome, class and enemy. Movement and attack feedback are GUI transforms/tints, not navigable real-time 3D or skeletal animation.
- New GUI-mock test exercises scene selection, pack interaction, input locking, single advance, combat entry, target selection and attack feedback. All Lua regression suites passed locally under texlua. Native Defold runtime and device layout still need verification.

## 2026-12-31 — company visual prototype
- Class-specific standing art with a stationary stone backdrop, fixed bottom CTA and compact conditional traits in the initial selector. The carousel clip is explicitly ordered beneath the CTA and name modal.
- Refuge shows the selected class sitting at a candlelit table or an empty chair when no character is available. Legible name, resources, health/mind bars, survival/combat stats and contextual treatment controls; existing expedition and mode actions preserved.
- Class art also replaces placeholder boxes in roster, recruitment and recovery cards. Dynamic button labels fit their allocated width; all previous game/service logic retained.
- Added a mock GUI regression covering initial swipe, short-swipe reset, naming cancel/confirm, class-art selection, hub/roster transitions and empty/unavailable state. All Lua suites pass locally; native Defold runtime/device layout still unverified. Town map, detailed characters/equipment and animation are future visual work.

## 2026-12-31 — illustrated town prototype
- Replaced the text-only building list with an original portrait town diorama, eleven labeled, independently tappable lots and eleven matching interior scenes. Building hit regions are aligned with the render's projected anchors.
- Refuge includes visible Town and Company roster buttons, horizontal swipes, and the existing vertical gestures. Each building has an explicit return button to the page it was opened from (town, refuge or roster).
- Existing recruitment, recovery, inventory, promotion and memorial service logic and save format are unchanged. Interior art is used on service headers, character cards and relevant shop/empty states.
- Mock GUI regressions exercise every entrance, matching interior frame, return path, map bounds/non-overlap, Blacksmith purchase and resale, hub-to-treatment shortcut, and horizontal map navigation. All Lua regression suites pass. Native Defold build and device visual verification remain outstanding.

