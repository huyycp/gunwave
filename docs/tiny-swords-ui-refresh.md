# Tiny Swords UI refresh

Status: implementation complete; landscape-only rendered UI verification passed. Physical-device verification remains blocked by the SDK/device bridge.
Source: supplied `assets/Tiny Swords (Free Pack).zip`.
Thread ID unavailable; task slug: tiny-swords-ui-refresh. The sandbox denied task-record writes under `.codex/tasks/`, so this is the execution record.

Current display constraint: the app is landscape-only. Portrait-responsive layout notes below are historical implementation context, not supported device orientation. The current capture set is `assets/screenshots/ui-fixed-2026-11-28-222152-ICT`.

## Asset roles

- RegularPaper: readable information cards, currency chips, HUD, pause and result panels.
- WoodTable: Home hero display frame, with light caption text.
- Banner: Campaign Map heading.
- BigBlue/BigRedButton Regular/Pressed: actions and stage markers. Disabled state uses the shared disabled tint; hover/selection uses Cursor_04 brackets.
- Cursor_01: mouse pointer in the RPG host and gameplay. Touch keeps normal controls.
- Existing SmallBar/BigBar frame/fill PNGs already match this Free Pack byte for byte; keep their horizontal cap-preserving renderer and cropped fill regions.
- Preserve the original PNGs. Assemble separated source cells at runtime, cache the assembled images in Flame, and render with nearest-neighbor filtering. Do not draw atlas gutters or stretch a full sheet.
- Old ribbon-button API remains compatible but routes actions to actual button states; Home actions call the button helper directly.

## Progress

- [x] Inspect source pack and current components
- [x] Import nine required UI sprites; verify exact bytes against supplied ZIP
- [x] Update shared assets and semantic usage while preserving pre-existing edits
- [x] Inspect shared-loader/caller diffs and pass `git diff --check`
- [x] Format touched renderer/host files with the installed Dart executable
- [x] Analyze all `lib` and `test`: no issues
- [x] Validate source pixel coordinates at center/interior seams: opaque for paper, wood, banner, and both blue button states
- [ ] Execute Flutter tests and visually inspect all screens at phone/tablet sizes

## Verification limits and next action

Added `test/views/game/ui/tiny_swords_sprites_test.dart` to check assembled dimensions, cache reuse and interior alpha.
The `fvm flutter test --no-pub test/views/game/ui test/views/rpg_ui --reporter compact` launch failed before running tests because the FVM shell could not write engine stamps outside this workspace.
Launching `flutter_tools.snapshot` with the installed Dart executable also failed opening the SDK cache lockfile.
Direct `dart analyze lib test` passes. Source PNG validation passed without installing dependencies.

Historical verification note: the focused Flutter commands were blocked by SDK cache permissions at that point. The landscape-only regression and rendered capture suites were later run successfully; see the final verification update below. No physical-device screenshots are claimed.

## Typography follow-up

User requested warmer font colors, larger paper text and smaller button labels.
Implemented semantic paper/body/heading/accent/muted colors, pale action labels
with a one-pixel shadow, larger menu text roles, and width/height fitting that
takes precedence over the preferred minimum size. Button size-vector changes
now refresh labels through a size listener. Preserved the bundled pixel font;
headings use slightly wider tracking. Adjusted the briefing map line to clear
the larger heading, and retained pale shadowed keyboard guidance over the map.

Verification: full direct Dart analysis of lib/test passes, formatting and
git diff --check pass. Updated button-role assertions and added a long-label /
in-place resize regression test. The focused Flutter test command was attempted
again but failed before running tests on the SDK cache lockfile. Live visual
verification remains pending; no new screenshot or passing runtime tests claimed.

## Home layout and play flow follow-up

Replaced the overflowing portrait footer with utility and currency rows, plus
actions grouped below their respective hero and stage panels. Hero Loadout
belongs under the hero. Campaign and the larger Play action sit under stage
details. Play launches the displayed unlocked stage with the selected hero,
or opens hero selection when needed. Loading disables launch; the host guards
against duplicate pushes. Campaign remains available to browse/change stages.

Added bounds/non-overlap and direct-launch/fallback/loading regression tests,
including portrait/landscape resizing. Full Dart analysis of lib/test passes;
formatting and git diff --check pass. Focused Home/layout tests were attempted,
but Flutter failed opening the SDK cache lockfile before executing any tests.
Next action: run the two focused test files and inspect the live Home screen
with SDK-cache access. Runtime bounds assertions and visual results remain unverified.

## Living island Home

Approved design: remove the hero portrait panel; show owned heroes roaming on
the island; tap to select; Play uses that hero; preserve hero upgrades and stage
navigation. Implementation uses a map-derived, connected walk graph from the
existing forest.tmx. Original forest.png and actors share one transform so
rotation cannot detach heroes from the land. Source collisions constrain route
edges. Decorative actors alternate idle/run, render by foot depth and show a
selection ring. A compact stage dock replaces the large paper layout. Home
selection persistence no longer recreates the simulation.

- [x] Export safe route graph and implement decorative movement
- [x] Integrate owned heroes, selection and responsive island/dock layout
- [x] Run standalone movement checks: 151 nodes, 160,000 frames across 16 heroes passed
- [x] Analyze lib/test and standalone checker: no issues
- [x] Format touched Dart files and pass git diff --check; review island/host diff
- [ ] Execute Home/widget tests and visually inspect the live island

The focused Home and layout Flutter tests were attempted but failed opening the
SDK cache lockfile before any tests ran. The standalone Dart movement check
runs without Flutter and passed. No live animation, tapping, sprite alignment,
or fresh screenshots have been verified. Exact next action: run the focused
Home/layout suites and inspect portrait/landscape with SDK-cache access.

Rebuild route data after changing the map:
`python3 tool/export_home_island_navigation.py`.
Verify movement:
`dart tool/check_home_island.dart`.


## Home correction from supplied screenshot

User clarified that Home must be only four main actions over a centered island
background, without stage details, currency cards or an inset preview.
Removed those Home overlays. The water backdrop now exactly matches the PNG
water color, eliminating the rectangular image edge. Four buttons sit in a
landscape row or portrait two-by-two grid. Play opens campaign selection.
Owned heroes still use the map transform and selection ring.

Replaced single-edge random backtracking with multi-tile destination routes,
immediate walking and a faster visible pace. Idle only at destinations.
Added component-tree motion coverage, plus standalone startup-displacement and
visited-node assertions. Standalone movement verification passed all 160,000
frames across 16 heroes, including immediate displacement and multi-tile trips.
Full Dart analysis and git diff --check pass.

Verification attempt: prepared a workspace-local Flutter SDK cache and scoped
tool config/temp directories under .koern-inputs without modifying the installed
SDK. The focused Home tests now reach the runner, but the sandbox denies its
127.0.0.1 server socket (errno 1). Zero screen tests executed. A fresh runtime
screenshot and visible animation/tap verification remain pending.

Current intended Home: four actions only (Hero Loadout, Shop, Settings, Play),
with the island centered over continuous water; no title, stage summary, wallet
panels or portrait card. Play opens Campaign Map. Only owned heroes are spawned.


## Corner-based Home layout

User specified the final positions: logo top left, Settings top right,
Hero/Shop bottom left, Play bottom right. Implemented a bundled-font Gunwave
wordmark because no logo image exists in the assets. Hero/Shop are side by side
in landscape and stacked in portrait; Play remains at bottom right. The island
fills the middle between these controls. Added corner-position assertions to
the existing bounds regression test. Full Dart analysis and git diff --check pass. Runtime positioning remains unverified because the sandbox blocks Flutter test sockets.

## Island/hero scale correction

The supplied screenshot showed heroes fixed in screen pixels over a small
fit-to-area island. Enlarged the island by 35% and changed hero visuals to a
constant map-space scale. Only the invisible 48px touch target remains fixed in
screen space; selection rings now follow the body rather than the tap target.
Added sprite-to-terrain scale and touch-target regression assertions.
Dart analysis, movement checks and git diff --check pass. Live visual verification remains pending because the sandbox blocks Flutter test sockets.

## Bidirectional cliff collision

User reported descent across elevation edges without stairs. Existing AABB
resolution is bidirectional for authored wall rectangles, but terrain levels
were not represented. Added map-derived cliff seams from Tiny Swords elevation
floor tiles, in layer order, with explicit stair connections. Register seams in
the shared grid so player walking/dashes and monsters use the same barriers.
Verified standalone cliff-seam/stair checks, including the actual forest
central platform (left/right/north/south cliff edges and its stair corridor).
The 150-node Home graph also passes 160,000 movement frames after adopting
the elevation rule. Full Dart analysis, formatting and git diff --check pass.
Added an AABB regression for descent/ascent and both stair directions.
Flutter runtime tests remain unexecuted because sandbox local sockets are
blocked; no in-game verification is claimed.

## Landscape-only visual verification update — 2026-11-28

- Landscape-only orientation is configured at Flutter startup, Android activity, and iOS supported-orientation level.
- Removed portrait viewport cases from the game UI, camera/control, and capture regression matrices.
- Captured and reviewed 12 screen states in English and Vietnamese at 640×360, 844×390, 1024×768, 1280×720, and 1920×1080. All 120 generated PNGs are landscape Flame test fixtures.
- The final capture folder includes its timestamp, app package version `1.0.0+1`, base revision `c2d95bf`, and recreation command.
- Focused UI/orientation suite passed 87 tests; the opt-in capture suite passed 120; full `fvm dart analyze lib test` and `git diff --check` passed. Physical-device screenshots remain unavailable.
