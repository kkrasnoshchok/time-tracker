---
name: Time Tracker v2 — Luminous
description: Native macOS menu-bar time tracker. Quiet cool-neutral surfaces, one saturated moment (the running timer), keyboard-first, English UI.
status: draft (type set A + Luminous palette chosen by user 2026-12-12; see 'Design decisions')
updated: 2026-12-14
sources:
  - personal-orchestrator/.atlas/results/2026-12-11-tt-v2-design-rework/index.html (approved prototype, "мне всё нравится")
  - personal-orchestrator/.atlas/results/2026-12-11-tt-v2-design-rework.md (decisions)
  - personal-orchestrator/.atlas/results/2026-12-12-tt-v2-fonts/index.html (type-set comparison)
  - Impeccable critique 2026-12-12 (contrast fix for ink-3)
colors:
  # light — Luminous (WGSN/Coloro Luminous Blue approximation, chosen 2026-12-12)
  canvas: '#EDF0F6'
  window: '#FFFFFF'
  sidebar: '#F5F7FB'
  raised: '#FFFFFF'
  sunken: '#F4F6FA'
  hover: '#1633B10B'
  press: '#1633B114'
  ink: '#121826'
  ink-2: '#4C5260'
  ink-3: '#646975'
  ink-4: '#B4B7BF'
  hairline: '#12182613'
  hairline-strong: '#12182621'
  accent: '#1633B1'
  accent-ink: '#FFFFFF'
  accent-soft: '#E8EFFE'
  accent-text: '#1A3AB8'
  danger: '#BA3538'
  danger-soft: '#FBEBEB'
  success: '#277A55'
  live-a: '#091C7C'
  live-b: '#1633B1'
  live-c: '#456FE9'
  live-ink: '#FFFFFF'
  live-stop-ink: '#091C7C'
  cat-meadow: '#6A9148'
  cat-lilac: '#9072BA'
  cat-maize: '#A57C13'
  cat-deep-teal: '#0F9D9A'
  cat-ember: '#C76D49'
  cat-slate: '#4F86C3'
  cat-clay: '#BB666F'
  cat-graphite: '#70747E'
  # dark
  canvas-dark: '#06080D'
  window-dark: '#101319'
  sidebar-dark: '#0B0D13'
  raised-dark: '#191C22'
  sunken-dark: '#0B0D13'
  hover-dark: '#8DAFFE0D'
  press-dark: '#8DAFFE17'
  ink-dark: '#ECEEF3'
  ink-2-dark: '#B7BBC3'
  ink-3-dark: '#9498A1'
  ink-4-dark: '#494D55'
  hairline-dark: '#C8D4FF13'
  hairline-strong-dark: '#C8D4FF24'
  accent-dark: '#6C93F4'
  accent-ink-dark: '#060E25'
  accent-soft-dark: '#182544'
  accent-text-dark: '#8DAFFE'
  danger-dark: '#ED7473'
  danger-soft-dark: '#ED74731F'
  success-dark: '#5DC291'
  live-a-dark: '#071869'
  live-b-dark: '#1633B1'
  live-c-dark: '#3C67E8'
  cat-meadow-dark: '#79A057'
  cat-lilac-dark: '#9F81CA'
  cat-maize-dark: '#B58B2B'
  cat-deep-teal-dark: '#24A6A3'
  cat-ember-dark: '#D17652'
  cat-slate-dark: '#5E96D4'
  cat-clay-dark: '#CC757E'
  cat-graphite-dark: '#888C96'
typography:
  micro-caps:
    fontFamily: ui
    fontSize: 11px
    fontWeight: 600
    letterSpacing: 0.07em
  caption:
    fontFamily: ui
    fontSize: 12px
    fontWeight: 400
    lineHeight: 1.45
  body:
    fontFamily: ui
    fontSize: 13px
    fontWeight: 400
    lineHeight: 1.4
  body-strong:
    fontFamily: ui
    fontSize: 13px
    fontWeight: 600
  entry-title:
    fontFamily: ui
    fontSize: 14px
    fontWeight: 600
    letterSpacing: -0.005em
  emphasis:
    fontFamily: ui
    fontSize: 15px
    fontWeight: 600
  live-title:
    fontFamily: ui
    fontSize: 17px
    fontWeight: 600
    letterSpacing: -0.01em
  input:
    fontFamily: ui
    fontSize: 20px
    fontWeight: 400
  display:
    fontFamily: display
    fontSize: 30px
    fontWeight: 600
    lineHeight: 1.05
    letterSpacing: -0.025em
  timer:
    fontFamily: ui
    fontSize: 46px
    fontWeight: 300
    lineHeight: 1.05
    letterSpacing: -0.035em
  hero-total:
    fontFamily: ui
    fontSize: 44px
    fontWeight: 300
    lineHeight: 0.95
    letterSpacing: -0.04em
  summary-total:
    fontFamily: ui
    fontSize: 38px
    fontWeight: 300
    lineHeight: 1
    letterSpacing: -0.035em
  time-mono:
    fontFamily: mono
    fontSize: 12px
    fontWeight: 500
  field-mono:
    fontFamily: mono
    fontSize: 13px
    fontWeight: 500
  kbd:
    fontFamily: ui
    fontSize: 11px
    fontWeight: 500
rounded:
  xs: 5px
  sm: 7px
  md: 10px
  lg: 14px
  xl: 16px
  full: 9999px
spacing:
  '0.5': 2px
  '1': 4px
  '2': 8px
  '3': 12px
  '4': 16px
  '5': 20px
  '6': 24px
  '8': 32px
  '10': 40px
  menubar-height: 22px
  control-height: 28px
  token-height: 24px
  token-height-large: 34px
  sidebar-width: 204px
  popover-width: 340px
  palette-width: 640px
  palette-field-height: 62px
  journal-time-column: 62px
  rail-width: 3px
components:
  category-token:
    height: '{spacing.token-height}'
    rounded: '{rounded.full}'
    typography: '{typography.caption}'
    textColor: '{colors.ink}'
    glyphSize: 16px
  category-token-ghost:
    height: '{spacing.token-height}'
    rounded: '{rounded.full}'
    textColor: '{colors.ink-2}'
    borderColor: '{colors.hairline-strong}'
  menubar-item:
    height: '{spacing.menubar-height}'
    rounded: 6px
    typography: '{typography.body}'
    glyphSize: 15px
  popover:
    width: '{spacing.popover-width}'
    rounded: '{rounded.xl}'
    backgroundColor: '{colors.window}'
    padding: '{spacing.2}'
  live-card:
    rounded: 11px
    padding: '{spacing.3}'
    gradientFrom: '{colors.live-b}'
    gradientTo: '{colors.live-a}'
    glow: '{colors.live-c}'
    textColor: '{colors.live-ink}'
    timer: '{typography.timer}'
    title: '{typography.live-title}'
  button-stop:
    height: '{spacing.control-height}'
    rounded: '{rounded.sm}'
    backgroundColor: '{colors.live-ink}'
    textColor: '{colors.live-stop-ink}'
  button-primary:
    height: '{spacing.control-height}'
    rounded: '{rounded.sm}'
    backgroundColor: '{colors.accent}'
    textColor: '{colors.accent-ink}'
  button-secondary:
    height: '{spacing.control-height}'
    rounded: '{rounded.sm}'
    backgroundColor: '{colors.raised}'
    borderColor: '{colors.hairline-strong}'
    textColor: '{colors.ink}'
  kbd-hint:
    typography: '{typography.kbd}'
    textColor: '{colors.ink-3}'
    borderColor: '{colors.hairline-strong}'
    rounded: '{rounded.xs}'
  palette:
    width: '{spacing.palette-width}'
    rounded: '{rounded.xl}'
    backgroundColor: '{colors.window}'
    fieldHeight: '{spacing.palette-field-height}'
    input: '{typography.input}'
    caretColor: '{colors.accent}'
    ghostCompletionColor: '{colors.ink-4}'
    noteColor: '{colors.ink-3}'
    timeShiftColor: '{colors.accent-text}'
    timeShiftBackground: '{colors.accent-soft}'
  palette-option:
    rounded: 9px
    padding: '{spacing.2}'
    selectedBackground: '{colors.press}'
    hoverBackground: '{colors.hover}'
    selectionMarkWidth: 2px
  journal-entry:
    timeColumn: '{spacing.journal-time-column}'
    railWidth: '{spacing.rail-width}'
    rounded: '{rounded.md}'
    title: '{typography.entry-title}'
    times: '{typography.time-mono}'
    duration: '{typography.body-strong}'
    hoverBackground: '{colors.hover}'
  journal-gap:
    height: 28px
    textColor: '{colors.ink-3}'
    lineColor: '{colors.hairline-strong}'
    actionColor: '{colors.accent-text}'
  day-strip-day:
    rounded: '{rounded.md}'
    selectedBackground: '{colors.raised}'
    selectedNumberColor: '{colors.accent-text}'
    barHeight: 4px
  summary-card:
    rounded: '{rounded.lg}'
    padding: '{spacing.4}'
    backgroundColor: '{colors.raised}'
    total: '{typography.summary-total}'
  composer:
    rounded: '{rounded.lg}'
    padding: '{spacing.3}'
    backgroundColor: '{colors.raised}'
    title: '{typography.emphasis}'
    timeFields: '{typography.field-mono}'
    warningBackground: '{colors.danger-soft}'
    warningColor: '{colors.danger}'
  category-row:
    rounded: '{rounded.md}'
    padding: '{spacing.2}'
    selectedBackground: '{colors.press}'
  category-swatch:
    size: 24px
    rounded: '{rounded.full}'
    selectedRing: 2px
    selectedRingOffset: 2px
  toast:
    rounded: '{rounded.md}'
    typography: '{typography.body}'
  nudge:
    rounded: '{rounded.md}'
    typography: '{typography.caption}'
    backgroundColor: '{colors.raised}'
---

## Brand & Style

Time Tracker v2 is a personal instrument, not a dashboard. It lives in the menu bar, gets out of the way in under two seconds, and only raises its voice for one thing: the timer that is running right now.

Posture ("Luminous"): cool neutral surfaces with a faint blue undertone, about 95% achromatic, in the spirit of Things. Category colors carry meaning and never decorate. The single saturated surface in the system is the **live card**, a blue gradient with light grain on the running timer. "Premium" comes from craft rather than ornament: Light-weight numerals, tabular figures, 2 px hairlines, a 4 pt rhythm, and short purposeful motion.

The interface is English-only and keyboard-first. Every primary action has a visible `kbd` hint.

Source of truth: this file wins over the HTML prototype when they disagree. The prototype is the visual reference for anything this file does not cover. Platform: macOS 27 SwiftUI with an `NSPanel` palette and a `MenuBarExtra`-style popover. Product scope and stack are in [application-design.md](../application-design.md).

## Design decisions (2026-12-12, user)

Chosen by the user after the Typography & Color lab (`personal-orchestrator/.atlas/results/2026-12-12-tt-v2-lab/index.html`, summary `2026-12-12-tt-v2-type-color-lab.md`):

- **Palette: Luminous.** WGSN × Coloro "Luminous Blue" (Coloro 125-28-38) is the single accent. Secondaries are muted and tinted, not saturated. Neutrals carry a faint blue undertone. Values above are the lab's `luminous` palette (`verification/palettes.py` is the source). **All hex values are approximations**: WGSN/Coloro publish only Coloro codes, no official hex, and Display P3 may render brighter than sRGB. Replace after checking a physical Coloro swatch if one is available.
- **Type set: A · Editorial.** SF Pro (UI and numerals) + New York (dates only) + SF Mono (time). Zero bundle cost: `Font.system(design:)`, `.fontDesign(.serif)`, `.monospaced`.
- **Aqua Splash is not used** as a second accent (1.81:1 on white; it reads as "lighter blue" next to Luminous). At most a highlight for selection/search in dark mode.
- **Confirmed by the user 2026-12-14:** the 6-step scale 11 · 13 · 16 · 20 · 30 · 44 (drops 12; timer 44 merges with hero total; keep 12 for `caption` if 11 is too small in the journal); Deep Green dark theme stays an experiment, default dark is blue-black.
- Resolved elsewhere: journal, popover, palette and stats follow prototype B; the palette closes right after start; tags are removed; UI is English-only; menu bar shows minutes, popover shows seconds; week comparison defaults to the full previous period.
- Open: the token ramp in the Typography section still lists the old 15 px / 12 px steps. Re-map it to the 6-step scale in the next pass; re-run the contrast table with the Luminous values (lab `contrast.json` has all pairs).


## Colors

Three tiers: raw hex values (frontmatter) → semantic roles (names below) → component tokens. Each role has a light value and a `-dark` value. In SwiftUI they become one Asset Catalog color set with *Any / Dark* appearances (`Color.ttInk`, etc.).

- **Surfaces.**
  - `{colors.canvas}` is behind everything (desktop tint, window backdrop).
  - `{colors.window}` is the content plane.
  - `{colors.sidebar}` is one step quieter than content (Linear 2026 pattern).
  - `{colors.raised}` is for cards and the selected day.
  - `{colors.sunken}` is for wells and inputs.
  - Dark mode uses blue-black (`#06080D` / `#101319` / `#191C22`), not grey.
- **Ink.**
  - `{colors.ink}`: titles and values.
  - `{colors.ink-2}`: secondary text.
  - `{colors.ink-3}`: meta, placeholders, `kbd`, gap labels.
  - `{colors.ink-4}`: disabled state, ghost completion and separators only. Never readable text.
  - **Changed vs prototype:** ink-3 is `#646975` (light) / `#9498A1` (dark); the prototype value measured 2.8–3.2:1. The prototype value measured 2.8–3.2:1 and failed for 11–12 px text (Impeccable `low-contrast` ×4).
- **Hairlines.** `{colors.hairline}` (7.5% ink) for dividers and `{colors.hairline-strong}` (13–14%) for control borders and dashed gaps.
- **Hover and press.** `{colors.hover}` and `{colors.press}` are ink-tinted alpha overlays, never solid greys.
- **Accent.** `{colors.accent}` (`#1633B1` / `#6C93F4`, Luminous Blue approximation) is used for:
  - the primary button and focus ring;
  - the caret;
  - the selected day number;
  - "+ Log" affordances.
  `{colors.accent-text}` is the readable-on-surface variant. `{colors.accent-soft}` is for the time-shift highlight and the success flash.
- **Live.** `{colors.live-a}` → `{colors.live-b}` with a `{colors.live-c}` corner glow, used only on the running-timer card (popover). The live card's text is always `{colors.live-ink}`.
- **Categories.** 8 slots, validated with the `dataviz` palette check for both themes (worst CVD pair ΔE 10.5 / 9.6, normal vision ≥ 19):
  - muted, equal-lightness set (OKLCH L≈0.61–0.63, C≈0.105–0.125): Meadow, Lilac, Maize, Deep teal, Ember, Slate, Clay;
  - Graphite is deliberately neutral and reserved for "Other".
  Chip and row backgrounds are the category color mixed into the surface: 13% in light, 20% in dark. Chip text stays `{colors.ink}`, never the category color. Light Maize is 3.3:1 against white (icon glyph ≥ 3:1 passes), so category color is never the only carrier of meaning: there is always a label, and charts have a table mode.
- **Danger and success.** `{colors.danger}` is for destructive actions and overlap warnings. `{colors.success}` is for "✓ Saved". Neither is used decoratively.

Verified contrast for text roles (WCAG 2.x ratio):

| Pair | Light | Dark |
|---|---|---|
| ink on window | 18.0:1 | 16.1:1 |
| ink-2 on raised | 7.6:1 | 7.6:1 |
| ink-3 on window / canvas | 5.1 / 4.5:1 | 5.3 / 5.7:1 |
| ink-3 on raised | 5.1:1 | 4.9:1 |
| accent-ink on accent | 6.3:1 | 5.9:1 |

## Typography

Roles are defined by family *slot* (`ui`, `display`, `mono`), so the type set can be swapped without touching components.

**Type set — default A (recommended), candidates B and C** (compare them in [the fonts page](../../../personal-orchestrator/.atlas/results/2026-12-12-tt-v2-fonts/index.html)):

| Slot | A · Native (default) | B · Geist | C · IBM Plex |
|---|---|---|---|
| `ui` | SF Pro — `Font.system(size:weight:)` | Geist (variable) | IBM Plex Sans (variable) |
| `display` | SF Pro, or New York via `.fontDesign(.serif)` | Geist, or Geist Serif | Plex Sans, or Plex Serif |
| `mono` | SF Mono — `.fontDesign(.monospaced)` | Geist Mono | IBM Plex Mono |
| Big-numeral tracking | −0.035em | −0.04em | −0.025em |
| Bundle | 0 | ≈ 0.5–1 MB, OFL, no RFN | ≈ 1.5–2 MB, OFL, RFN "Plex": ship unmodified |

There is also a cheap hybrid: **A + Geist Mono only in the `mono` slot**, about 100 KB. Until the user picks a set, implement A behind a `TypeSet` enum so B or C is a one-file change.

Ramp:

| Role | Size | Weight | Where |
|---|---|---|---|
| `micro-caps` | 11 | 600, uppercase, +0.07em | eyebrows, day names, section labels |
| `caption` | 12 | 400 | meta, notes, popover footer |
| `body` / `body-strong` | 13 | 400 / 600 | default macOS body; durations |
| `entry-title` | 14 | 600 | journal entry title |
| `emphasis` | 15 | 600 | composer title, day number |
| `live-title` | 17 | 600 | running entry title in the live card |
| `input` | 20 | 400 | palette field |
| `display` | 30 | 600 (serif 500; Geist Serif 400) | screen headlines |
| `summary-total` / `hero-total` / `timer` | 38 / 44 / 46 | **300 Light** | the "premium" numerals |
| `time-mono` / `field-mono` | 12 / 13 | 500 | journal timestamps, time fields |

Rules:

- **All time is tabular.** Apply `.monospacedDigit()` to every duration, clock, total and percentage. Set B needs the `tnum` feature, because Geist figures are proportional by default. Set C is tabular by default.
- Seconds in the live timer are 50% size at 55% opacity. The menu bar shows `h:mm` only.
- Units in big totals (`h`, `m`) are 18–20 pt in `{colors.ink-3}`.
- Body is 13 pt (it was 15 in v1). Map roles to Dynamic Type through `relativeTo:` (`.body`, `.caption`, `.title`) so accessibility sizes still scale.
- Allowed weights: 300 (big numerals only), 400, 500, 600. No 700+.

## Layout & Spacing

The base unit is 4 pt: `{spacing.1}`, `{spacing.2}` … `{spacing.10}`. `{spacing.0.5}` (2 pt) is only for hairline gaps, such as between segments of the category bar. The prototype has some 9/11/14 px paddings; the SwiftUI build snaps them to the nearest 4 pt step.

Fixed metrics:

- Menu bar item height: `{spacing.menubar-height}` (22 pt, Bjango).
- Popover width: `{spacing.popover-width}`.
- Palette width: `{spacing.palette-width}`, field height `{spacing.palette-field-height}`.
- App window sidebar: `{spacing.sidebar-width}`.
- Journal time column: `{spacing.journal-time-column}`, plus a 3 pt category rail.
- Controls: `{spacing.control-height}`.
- Window padding: 24 pt sides, 20 pt top for the headline block.
- Journal: timeline left plus a 268 pt summary column on the right, gap `{spacing.6}`.
- Stats: chart card plus a 290 pt side column.
- Window minimum size: 900 × 600. Below 900 pt the sidebar collapses (`NavigationSplitView` handles this).

## Elevation & Depth

Depth comes mostly from tone, with shadows kept very light:

| Level | Use | Light | Dark |
|---|---|---|---|
| 0 | content plane | none | none |
| 1 | cards, selected day, raised inputs | 0 1 2 ink 6% + 1 px ink 5% ring | 1 px `#BEC8FF` 7% ring only |
| 2 | composer, nudge, toast, tooltips | 0 12 32 −10 navy 22% + ring | 0 16 40 −12 black 60% + ring |
| 3 | popover, palette, app window | 0 30 70 −20 navy 38% + ring | 0 40 90 −20 black 75% + ring |

Popover and palette use system materials (`.regularMaterial` / `NSVisualEffectView`) at about 92–94% tint over `{colors.window}`. If the macOS 27 Liquid Glass popover chrome is adopted, it replaces this layer; tokens inside the popover stay the same.

## Shapes

Radii nest, outer to inner: `{rounded.xl}` (16, popover and palette) → 11 (live card) → `{rounded.lg}` (14, cards and composer) → `{rounded.md}` (10, rows and days) → `{rounded.sm}` (7, buttons) → `{rounded.xs}` (5, `kbd`). Category tokens and swatches are `{rounded.full}`. Category icons are SF Symbols (16 pt) on a filled circle. Line icons use a 1.6 pt stroke.

## Components

Anatomy and states. Behavior rules (keyboard, parsing, undo) are in the prototype decisions and will move to `EXPERIENCE.md` (open question 2).

- **Category token** (`category-token`). Circle glyph in the category color plus the name.
  - Ghost variant (`category-token-ghost`): dashed. It shows the default category before any typing.
  - "Armed" state: a 1.5 pt category ring plus a 3 pt 25% halo. It appears on the first ⌫ at the start of the field.
  - Pops in with the spring (see Motion).
  - Large variant: 34 pt, used in the category editor preview.
- **Menu bar item** (`menubar-item`).
  - Idle: outline clock glyph.
  - Running: category glyph + name + `h:mm`.
  - After a start it plays the "tick" animation (1.5 pt dip with a spring).
- **Popover** (`popover`), top to bottom:
  1. **Live card** (`live-card`): category token, "since 14:05", editable title, timer, day ribbon 08–20 by category (the current segment breathes 2.4 s), then **Stop ⌘.** (`button-stop`) and **Switch ⌃⌥T**.
  2. Always-visible note field with autosave ("Autosaves · ⌃⌥N from anywhere").
  3. Footer: "Today 4h 20m" and "Journal ⌘J".
  - Idle popover: no live card; a "Start ⌃⌥T" row plus the last 3 entries to resume. [ASSUMPTION: idle layout not drawn in prototype.]
- **Palette** (`palette`, `palette-option`).
  - Field: search glyph · token (or ghost token) · rich text.
  - Ghost completion in `{colors.ink-4}`; ⇥ accepts it.
  - `-15m` highlighted as a time shift; `// note` in italic `{colors.ink-3}`.
  - List of options. The selected option gets a `{colors.press}` background and a 2 pt accent mark (scaleY .4 → 1).
  - The action row shows the parse: "started 14:10 · 15m ago · with note".
  - Footer: `kbd` hints (⇥ category, ⌫ edit chip, // note, -20m earlier, ↑↓, ↩ start).
  - An unknown word offers "New category “Writing”" with the next free color.
- **Journal**
  - **Day strip:** 7 `day-strip-day` buttons with a 4 pt per-category mini bar. Today has an accent dot; future days are disabled at 38%.
  - **Entry** (`journal-entry`): times in `time-mono` (end time in ink-3) · 3 pt rail in the category color · title / token / note · duration right-aligned with tabular figures.
    - Hover shows the "eyelash": a 2 pt category bar slides in from the left.
    - Hover also reveals edit/delete actions and "+ Add note" when the note is empty.
    - A running entry shows its duration in `{colors.accent-text}` and a fading rail.
  - **Gap** (`journal-gap`): dashed line and "20m untracked". On hover it becomes "+ Log 20m" in accent, which opens the composer prefilled with the gap bounds.
  - **Summary card** (`summary-card`): total (Light), stacked category bar, rows with % column, footer facts (first start, recording since, untracked gaps).
- **Manual entry composer** (`composer`), inline in the timeline and shared by add and edit:
  - Row 1: token + title.
  - Row 2: start–end in `field-mono` (↑↓ ±5 min, ⇧ ±15) and a live duration.
  - Presets 15m / 30m / 1h / Whole gap.
  - Overlap warning (`warningBackground`): "Overlaps Team sync 10:45–11:20" with **Trim to 10:25–10:45**. The draft is never lost.
  - ⌘↩ save, Esc cancel. Delete is undoable through a toast.
- **Categories.**
  - List rows (`category-row`): icon, name, color name, month sparkline, hours.
  - Editor:
    - live token preview and menu-bar preview;
    - name;
    - 8 `category-swatch` options, selected one shown with a 2 pt ring at 2 pt offset and a white center dot;
    - 16-icon grid (SF Symbols);
    - ⌘↩ save.
  - A category in use can only be archived; an unused one can be deleted with undo.
- **Stats.**
  - Day / Week / Month segmented control.
  - Hero total plus a comparison pill ("+1h 05m vs full Nov 30 – Dec 6").
  - Stacked bars: 2 pt gaps, top-only radius, tooltip, "Show as table".
  - "so far" label on the current period, plus "Week in progress · day 4 of 7".
- **Feedback.**
  - Toast (`toast`) at bottom center, with an action ("Undo").
  - Nudge (`nudge`) under the menu bar for 3 s: "Started … · Add note ⌃⌥N".
  - "✓ Saved" appears 380 ms after a note edit settles.

## Do's and Don'ts

- **Do** keep color semantic. Category color appears on glyphs, rails, bars and 13–20% tints. Accent appears on actions and focus.
- **Do** use tabular figures for every number that changes, and a Light weight for any number ≥ 38 pt.
- **Do** show a `kbd` hint for every primary action, and keep the full keyboard path.
- **Do** honor Reduce Motion. Breathing, pulse, tick and spring all collapse to opacity or no animation.
- **Don't** put a second saturated gradient anywhere. The live card is the only one.
- **Don't** use `{colors.ink-4}` for readable text, or the category color for chip text.
- **Don't** pulse decoratively. The only live indicators are the breathing ribbon segment and the menu bar time. The sidebar "now" dot is static. (Impeccable `pulsing-dot`.)
- **Don't** use colored glows on dark surfaces. The live card's corner glow stays inside the card and is not a shadow. (Impeccable `dark-glow` / `radial-halo`.)
- **Don't** add weights above 600 or sizes outside the ramp.

## Motion

| Token | Value | Use |
|---|---|---|
| `fast` | 140 ms, ease-out `cubic-bezier(.2,.8,.2,1)` | hover, selection mark, row actions |
| `base` | 160 ms, ease-out | popover and palette in/out, theme change |
| `slow` | 180 ms, ease-out | composer grow, toast and nudge |
| `spring` | 180 ms, `cubic-bezier(.3,1.35,.5,1)` | token pop, menu bar tick |
| `press` | 90 ms, scale .97 | buttons |
| `breathe` | 2.4 s, opacity 1 ↔ .6 | current ribbon segment only |

SwiftUI:

- `fast`, `base`, `slow`: `.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.14 / 0.16 / 0.18)`.
- `spring`: `.snappy(duration: 0.18, extraBounce: 0.15)`. [ASSUMPTION: closest native equivalent; tune on device.]
- Gate every animation on `@Environment(\.accessibilityReduceMotion)`.

## SwiftUI implementation

- **Colors.** `Assets.xcassets/Colors/<role>.colorset` with Any/Dark values from the frontmatter. Expose them through `extension Color { static let ttInk = Color("ink") … }`. Category slots live in an `enum CategoryColor: CaseIterable` (indigo…graphite) that is stored by slot, not by hex.
- **Type.** `enum TypeSet { case native, geist, plex }` and `struct TTFont` with static roles (`.timer`, `.timeMono`, …). Each role returns `Font.system(size:weight:design:)` for `.native`, or `Font.custom(name, size:, relativeTo:)` for the others, plus `.monospacedDigit()` where the role is numeric. Custom fonts are registered through `ATSApplicationFontsPath`, with OFL.txt and an Acknowledgements entry in the bundle.
- **Spacing and radius.** `enum Space { static let s1: CGFloat = 4 … }` and `enum Radius { … }`, mirroring the frontmatter names.
- **Motion.** `enum TTMotion { static let fast = Animation.timingCurve(…) }`, plus a `reduceMotion`-aware helper `withTTAnimation(_:_:)`.

## Assumptions

- [ASSUMPTION: type set A (Native SF) is the working default until the user picks from the fonts page.]
- [ASSUMPTION: the ink-3 contrast fix from the Impeccable critique is accepted; it changes the look of meta text slightly.]
- [ASSUMPTION: the idle popover layout and the `.snappy` spring mapping are extrapolated, not drawn or measured in the prototype.]
- [ASSUMPTION: Liquid Glass adoption for popover chrome is undecided; tokens are written so they survive either choice.]

## Open questions

1. **Final type set:** A, B, C, or the A + Geist Mono hybrid. Owner: user. Revisit: after reviewing the fonts page in Safari.
2. **EXPERIENCE.md:** move behavior rules (palette grammar, undo, overlap, empty/error states, keyboard map, conflicts check for ⌘. and ⌃⌥N) into a sibling contract. Owner: Sally. Revisit: before the first v2 UI ticket.
3. **Palette error states** (bad shift such as `-15h`, start before the previous end) and a syntax cheat sheet (⌘/). These are Impeccable findings F2 and F3. Owner: user + Sally. Revisit: with EXPERIENCE.md.
