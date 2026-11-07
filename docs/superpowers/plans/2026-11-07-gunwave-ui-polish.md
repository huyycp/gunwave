# Gunwave Pixel UI Polish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:executing-plans` to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Polish the existing Tiny Swords-inspired Flame UI so menus, buttons, ability controls, and transient feedback are clearer and more responsive without changing campaign rules.

**Architecture:** Extend the existing Flame asset components and scene snapshots. Menus remain `RpgMenuScene` subclasses, combat remains driven by immutable `CombatHudSnapshot` values, and the host/runtime continue to own navigation, input, and persistence. New visual behavior is local to reusable components and does not add a Flutter UI layer.

**Tech Stack:** Flutter 3.47.4 / Dart 3.13.3 through FVM, Flame 1.36.0, Flame test helpers, Riverpod host state, Tiny Swords PNG assets, local bitmap font.

**Spec:** `docs/superpowers/specs/2026-11-07-gunwave-ui-polish-design.md`

## Global Constraints

- Keep all visible RPG UI in Flame components and reuse the existing nine-slice panels, button states, bitmap font, bars, icons, and pixel feedback primitives.
- Do not add a new dependency, external art pack, flattened screen image, or parallel Flutter game-UI system.
- Preserve landscape safe-area layout, independent 48 logical-pixel hit areas, English/Vietnamese bitmap glyph handling, and Flame snapshot/callback boundaries.
- Keep campaign rules, input modes, localization, persistence, and stage flow unchanged.
- Use the checked-in Tiny Swords materials only; do not copy external reference art into the repository.
- Verify on the `ip16_18.2` simulator and save final captures under `assets/screenshots/`.

## Review Focus

- Compact landscape screens must keep title, panels, controls, and touch targets inside the viewport; pin this in existing responsive menu/HUD tests.
- An ability with no visual-style mapping must still render a safe neutral badge and never crash; pin this in the ability badge and HUD tests.
- Cooldown transitions must not leave a stale mask, pulse, or disabled state after readiness returns; pin this in the HUD snapshot test.
- Disabled and selected buttons must gate callbacks while still exposing an obvious visual state; pin this in the asset-button and campaign-map tests.
- Long English/Vietnamese labels must remain readable and fitted after the new label offset; pin this in the existing bitmap/button and menu layout tests.

### Task 1: Shared button state and ability badge

**Files:**
- Create: `lib/views/game/ui/components/ability_badge_component.dart`
- Modify: `lib/views/game/ui/components/asset_button_component.dart`
- Modify: `lib/data/constants/game/game_hud_style.dart`
- Test: `test/views/game/ui/ability_badge_component_test.dart`
- Modify: `test/views/game/ui/asset_button_component_test.dart`

**Interfaces:**
- `AssetButtonComponent` gains `selected`, `labelOffset`, and a `selected` argument on `load`; `visualState` uses the hovered sprite for a selected enabled button while pressed state still wins.
- `AbilityBadgeComponent` consumes an `AbilityVisualStyle` or a neutral fallback and exposes `setState({required bool enabled, required bool active, required double cooldownProgress})` plus `pulse()`; it renders a small pixel glyph, a clipped cooldown mask, and a short ready ring without Flutter widgets.

- [ ] **Step 1: Add failing component tests.**

```dart
testWithFlameGame('ability badge exposes ready, active, and cooldown state',
    (game) async {
  final badge = AbilityBadgeComponent(
    style: AbilityVisualStyle.flameBrand,
    size: Vector2.all(28),
  );
  await game.ensureAdd(badge);
  badge.setState(enabled: false, active: false, cooldownProgress: .75);
  expect(badge.isEnabled, isFalse);
  expect(badge.cooldownProgress, .75);
  badge.setState(enabled: true, active: true, cooldownProgress: 0);
  expect(badge.isActive, isTrue);
  expect(badge.cooldownProgress, 0);
});
```

Add a button test that sets `selected = true`, confirms `visualState == GameButtonState.hovered`, then applies `labelOffset` and verifies the label's local position changes while disabled buttons still reject taps.

- [ ] **Step 2: Run the focused tests and confirm they fail for the missing API.**

Run: `fvm flutter test --no-pub test/views/game/ui/ability_badge_component_test.dart test/views/game/ui/asset_button_component_test.dart --reporter expanded`

Expected: the new badge file/API and selected-state assertions fail before implementation.

- [ ] **Step 3: Implement the shared states.**

Add `selected` and a mutable `_labelOffset` to `AssetButtonComponent`; centralize label placement in `_updateLabelPosition()` so resizing and offset updates use the same optical baseline. Keep the existing callback gating and minimum hit-area calculation unchanged.

Implement `AbilityBadgeComponent` as a `PositionComponent` with `Paint()..isAntiAlias = false`. Snap glyph cells to a fixed grid, draw a dark outline plus the style color, clip a dark cooldown mask from bottom to top using `cooldownProgress.clamp(0, 1)`, and let `pulse()` decay for less than one second in `update()`. If the style is null, render the neutral four-pixel diamond instead of dereferencing an icon.

Add shared badge dimensions, pixel cell size, pulse duration, and cooldown overlay colors to `GameHudStyle`; keep all values named constants.

- [ ] **Step 4: Run the focused tests and format the changed files.**

Run: `fvm flutter test --no-pub test/views/game/ui/ability_badge_component_test.dart test/views/game/ui/asset_button_component_test.dart --reporter expanded`

Run: `fvm dart format lib/data/constants/game/game_hud_style.dart lib/views/game/ui/components/asset_button_component.dart lib/views/game/ui/components/ability_badge_component.dart test/views/game/ui/ability_badge_component_test.dart test/views/game/ui/asset_button_component_test.dart`

Expected: tests pass and formatting produces no diff.

- [ ] **Step 5: Commit the shared UI component change.**

```bash
git add lib/data/constants/game/game_hud_style.dart lib/views/game/ui/components/asset_button_component.dart lib/views/game/ui/components/ability_badge_component.dart test/views/game/ui/ability_badge_component_test.dart test/views/game/ui/asset_button_component_test.dart
git commit -m "feat: add pixel ability badge states"
```

### Task 2: Menu hierarchy, currency chips, and selection states

**Files:**
- Modify: `lib/views/rpg_ui/scenes/rpg_menu_scene.dart`
- Modify: `lib/views/rpg_ui/scenes/home_hub_scene.dart`
- Modify: `lib/views/rpg_ui/scenes/campaign_map_scene.dart`
- Modify: `lib/views/rpg_ui/scenes/settings_scene.dart`
- Test: `test/views/rpg_ui/home_hub_scene_test.dart`
- Modify: `test/views/rpg_ui/campaign_map_scene_test.dart`
- Modify: `test/views/rpg_ui/settings_scene_test.dart`

**Interfaces:**
- `RpgMenuScene.addButton` forwards optional `selected` state to `AssetButtonComponent.load`.
- Home Hub owns two small `AssetPanelComponent` chips behind the campaign gold and status-point values; the values remain snapshot-driven and localized.
- Campaign Map marks `snapshot.selectedStageId` as selected; Settings marks the active input mode as selected while preserving the existing `[x]` text for localization/test compatibility.

- [ ] **Step 1: Add failing layout/state assertions.**

Extend the Hub test to find four panel children (hero, campaign, gold chip, status chip), assert the chip values are present, and assert all chip bounds stay inside `contentBounds` at `640x360`.

Extend the Campaign Map test with a snapshot whose selected stage is unlocked and assert that stage button reports `selected == true` while a locked stage reports `selected == false`.

Extend the Settings test to assert the selected play-mode button reports `selected == true` and remains enabled only as an action target when the user chooses another mode.

- [ ] **Step 2: Run the focused menu tests and confirm the new expectations fail.**

Run: `fvm flutter test --no-pub test/views/rpg_ui/home_hub_scene_test.dart test/views/rpg_ui/campaign_map_scene_test.dart test/views/rpg_ui/settings_scene_test.dart --reporter expanded`

Expected: chip count/value and selected-state assertions fail before the scene changes.

- [ ] **Step 3: Implement the menu polish.**

In `RpgMenuScene.addButton`, accept `bool selected = false` and forward it. In `HomeHubScene.loadScene`, create `_goldPanel` and `_statusPointsPanel` beside the existing currency labels. In `layoutScene`, size each chip to its text plus named padding, place them in the header gap before Settings, and use `light: true` for chip labels/values so the state reads against the dark backdrop.

In `CampaignMapScene`, pass `selected: stage.id == snapshot.selectedStageId` when creating each stage node. In `SettingsScene`, pass `selected: snapshot.selectedPlayMode == mode` to each input-mode button and keep the localized `[x]` label. Keep the existing scene panels, safe-area bounds, and action callbacks unchanged.

Use existing `AppTypography` roles consistently: scene titles stay headline-sized, chip labels use title-medium, and chip values use title-large only when their fitted width allows it. Reuse the existing button label fitting instead of introducing a second text scaler.

- [ ] **Step 4: Run menu tests, format, and check the diff.**

Run: `fvm flutter test --no-pub test/views/rpg_ui/home_hub_scene_test.dart test/views/rpg_ui/campaign_map_scene_test.dart test/views/rpg_ui/settings_scene_test.dart --reporter expanded`

Run: `fvm dart format lib/views/rpg_ui/scenes/rpg_menu_scene.dart lib/views/rpg_ui/scenes/home_hub_scene.dart lib/views/rpg_ui/scenes/campaign_map_scene.dart lib/views/rpg_ui/scenes/settings_scene.dart test/views/rpg_ui/home_hub_scene_test.dart test/views/rpg_ui/campaign_map_scene_test.dart test/views/rpg_ui/settings_scene_test.dart`

Run: `git diff --check`

Expected: focused tests pass, formatting is clean, and no unrelated file is staged.

- [ ] **Step 5: Commit the menu polish.**

```bash
git add lib/views/rpg_ui/scenes/rpg_menu_scene.dart lib/views/rpg_ui/scenes/home_hub_scene.dart lib/views/rpg_ui/scenes/campaign_map_scene.dart lib/views/rpg_ui/scenes/settings_scene.dart test/views/rpg_ui/home_hub_scene_test.dart test/views/rpg_ui/campaign_map_scene_test.dart test/views/rpg_ui/settings_scene_test.dart
git commit -m "feat: clarify RPG menu hierarchy"
```

### Task 3: Combat ability control and transient feedback

**Files:**
- Modify: `lib/views/game/ui/components/combat_hud_component.dart`
- Modify: `lib/views/game/gunwave.dart`
- Modify: `test/views/game/ui/combat_hud_component_test.dart`
- Modify: `test/views/game/ui/responsive_combat_hud_test.dart`
- Test: `test/views/game/ui/ability_hud_visual_state_test.dart`

**Interfaces:**
- `CombatHudSnapshot` adds `AbilityVisualStyle? abilityStyle`, `double abilityCooldownProgress`, and `bool abilityActive` with safe defaults.
- `CombatHudComponent.load` accepts `AbilityVisualStyle? abilityStyle`; it mounts one `AbilityBadgeComponent` inside the ability button and keeps the existing pause/activation callbacks.
- `Gunwave._updateCombatHud` derives style from `abilities.ability?.definition.key`, derives progress from the ability definition cooldown in seconds, and passes active/cooldown state without changing ability activation rules.

- [ ] **Step 1: Add failing HUD state tests.**

Add a test that loads the HUD with `AbilityVisualStyle.thunderCrash`, updates a ready snapshot, then updates a cooldown snapshot and verifies the badge state follows `abilityAvailable`, `abilityActive`, and `abilityCooldownProgress`. Add a no-style snapshot assertion that the HUD still loads and the badge is present.

Add a responsive assertion that the badge remains inside the ability button at `640x360` and `1920x1080`.

- [ ] **Step 2: Run the focused HUD tests and confirm the new fields fail.**

Run: `fvm flutter test --no-pub test/views/game/ui/combat_hud_component_test.dart test/views/game/ui/responsive_combat_hud_test.dart test/views/game/ui/ability_hud_visual_state_test.dart --reporter expanded`

Expected: the snapshot fields, badge child, and visual-state assertions fail before implementation.

- [ ] **Step 3: Implement icon-first ability feedback.**

Load the badge only when the ability button is visible; set `abilityButton.labelOffset` below the glyph and position the badge in the upper center of the button. In `updateSnapshot`, call `badge.setState(...)`, trigger `badge.pulse()` only on a false-to-true readiness transition, and keep disabled button callbacks gated by `AssetButtonComponent`.

Add `_noticeBasePosition` and `_noticeRevealProgress` to `CombatHudComponent`. `showNotice()` resets reveal progress; `update()` advances it over a named short duration and slides the notice panel/text from a small left offset to the layout position before the existing timeout hides it. `onGameResize()` refreshes the base position so rotation/resize cannot leave the notice displaced.

In `Gunwave._updateCombatHud`, use:

```dart
final definition = abilities.ability?.definition;
final cooldownSeconds = (definition?.cooldownMs ?? 0) / 1000;
final cooldownProgress = cooldownSeconds <= 0
    ? 0.0
    : (abilities.cooldownRemaining / cooldownSeconds).clamp(0.0, 1.0);
final abilityStyle = definition == null
    ? null
    : AbilityVisualStyle.forKey(definition.key);
```

Pass these values into `CombatHudSnapshot`. Do not change `AbilityController.activate`, cooldown arithmetic, or world `AbilityFeedback` ownership.

- [ ] **Step 4: Run HUD tests, format, and analyze the changed surface.**

Run: `fvm flutter test --no-pub test/views/game/ui test/views/game/abilities/game_hud_feedback_test.dart --reporter expanded`

Run: `fvm dart format lib/views/game/ui/components/combat_hud_component.dart lib/views/game/gunwave.dart test/views/game/ui/combat_hud_component_test.dart test/views/game/ui/responsive_combat_hud_test.dart test/views/game/ui/ability_hud_visual_state_test.dart`

Run: `fvm dart analyze lib/views/game/ui lib/views/game/gunwave.dart test/views/game/ui`

Expected: all focused HUD/feedback tests pass and analysis reports no issues.

- [ ] **Step 5: Commit the combat polish.**

```bash
git add lib/views/game/ui/components/combat_hud_component.dart lib/views/game/gunwave.dart test/views/game/ui/combat_hud_component_test.dart test/views/game/ui/responsive_combat_hud_test.dart test/views/game/ui/ability_hud_visual_state_test.dart
git commit -m "feat: polish combat ability feedback"
```

### Task 4: Full verification and simulator captures

**Files:**
- Create: `assets/screenshots/ui-polish-home.png`
- Create: `assets/screenshots/ui-polish-campaign-map.png`
- Create: `assets/screenshots/ui-polish-stage-briefing.png`
- Create: `assets/screenshots/ui-polish-hero-loadout.png`
- Create: `assets/screenshots/ui-polish-shop.png`
- Create: `assets/screenshots/ui-polish-settings.png`
- Create: `assets/screenshots/ui-polish-combat.png`
- Create: `assets/screenshots/ui-polish-pause.png`
- Create: `assets/screenshots/ui-polish-result.png`

- [ ] **Step 1: Run the complete relevant test suites.**

Run: `fvm flutter test --no-pub test/views/game/ui test/views/rpg_ui test/views/game/abilities`

Expected: all existing and new UI/ability tests pass.

- [ ] **Step 2: Run project analysis and formatting checks.**

Run: `fvm dart analyze lib test`

Run: `fvm dart format --output=none lib/data/constants/game/game_hud_style.dart lib/views/game/ui lib/views/game/gunwave.dart lib/views/rpg_ui/scenes test/views/game/ui test/views/rpg_ui`

Run: `git diff --check`

Expected: analysis reports no issues, format check exits successfully, and diff check is clean.

- [ ] **Step 3: Hot-reload the pinned iOS run and capture the baseline/final screens.**

Keep `fvm flutter run -d EEF5C065-21E1-4051-9EAA-9C4B7C76A6AC -t lib/main_dev.dart` as the only runtime target. Navigate through the existing Flame actions on the simulator, and after each stable state save a PNG with:

```bash
xcrun simctl io EEF5C065-21E1-4051-9EAA-9C4B7C76A6AC screenshot assets/screenshots/ui-polish-home-portrait.png
sips -r 270 assets/screenshots/ui-polish-home-portrait.png --out assets/screenshots/ui-polish-home.png
```

Use the same portrait-intermediate/270-degree rotation for the other eight captures so the checked-in images are landscape. Confirm each image is non-empty and has the expected `2556x1179` landscape dimensions; keep the portrait intermediates out of the final asset folder.

- [ ] **Step 4: Inspect captures and final diff.**

Open the nine landscape PNGs and check: no clipped panels, readable bitmap labels, clear primary/selected/disabled states, ability cooldown/ready treatment, no notice overlap with health/boss panels, and no unrelated file changes. Run `git status --short` and confirm only intended source/tests plus requested screenshots are present.

- [ ] **Step 5: Commit the capture set if the repository is tracking screenshots.**

```bash
git add assets/screenshots/ui-polish-*.png
git commit -m "chore: capture polished RPG UI screens"
```

If screenshots are intentionally kept as local review artifacts, leave them untracked and report their absolute paths instead of staging them.
