# Gunwave Pixel UI Polish — Design Brief

**Status:** Approved in chat; written spec pending review.

## Goal

Polish the existing solo RPG interface so the current Tiny Swords-inspired screens feel more readable, responsive, and game-like without replacing the asset language or changing campaign rules.

## Scope

- Keep all visible RPG UI in Flame components and reuse the existing nine-slice panels, button states, bitmap font, bars, icons, and pixel feedback primitives.
- Establish a tighter visual hierarchy: page title/header, currency/status chips, dominant hero or campaign content, one obvious primary action, and quieter secondary actions.
- Strengthen button feedback with clearer pressed/disabled/selected states, optical label alignment, and a small press/ready response that does not require a new dependency.
- Improve combat ability presentation from a text-only action into an icon-first skill control with readable readiness/cooldown state, a ready pulse, and localized status text.
- Improve transient feedback for notices, ability casts, damage/healing, pause, and stage results while keeping gameplay readable and avoiding decorative motion that obscures the map.
- Capture the final Hub, Campaign Map, Stage Briefing, Hero Loadout, Shop, Settings, Combat HUD, Pause, and Result screens under `assets/screenshots/` from the `ip16_18.2` run.

## Technical direction

Use the current shared tokens in `GameMenuStyle`, `GameHudStyle`, `GameColors`, and `AppTypography`. Extend shared components only when multiple scenes need the behavior; do not add a parallel widget system, external UI package, or new art pack. Preserve the existing safe-area and landscape responsive layout, 48 logical-pixel hit areas, English/Vietnamese bitmap glyph handling, and Flame snapshot/callback boundaries.

## Research constraints

The official Tiny Swords update emphasizes banners, ribbons, buttons, live bars, icons, and stretchable UI pieces. Its current page still documents 64×64 map tiles, 100 ms animation timing, and modification for personal/commercial projects with no redistribution. Pixel UI references consistently favor one shared frame language, a clear selected state, one outline/corner treatment, and real-size readability. These principles guide the polish; no external artwork is copied into the app.

## Acceptance criteria

- Every existing RPG scene remains dynamic and navigable, with no flattened screen-image replacement.
- Primary actions and selected/disabled states are visually obvious at compact, baseline, and wide landscape sizes.
- Ability readiness, cooldown, and activation feedback are understandable without relying on color alone.
- Existing gameplay/input/localization behavior remains intact.
- Focused UI tests, static analysis, formatting, and simulator captures pass for the changed surfaces.
