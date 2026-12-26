# Luminous contrast table (E03A-REQ-03)

Re-run 2026-12-17 on the Luminous values of [DESIGN.md](DESIGN.md) frontmatter, light and blue-black dark. WCAG 2 contrast ratio; translucent colors (`danger-soft` dark) are composited over `window` first. The same pairs are pinned in `AppTests/DesignTokenTests.swift` (`textRolesMeetTheContrastFloor`), so a token change that breaks a floor fails the app tests.

Generator: `python3 contrast.py docs/v2/DESIGN.md` (kept in the orchestrator results folder for 2026-12-17; reads the frontmatter, no dependencies).

| Text | Surface | Light | Dark | Floor |
|---|---|---:|---:|---|
| `ink` | `window` | 17.73 | 16.02 | ≥ 4.5 |
| `ink` | `canvas` | 15.53 | 17.26 | ≥ 4.5 |
| `ink` | `sunken` | 16.39 | 16.73 | ≥ 4.5 |
| `ink-2` | `window` | 7.83 | 9.66 | ≥ 4.5 |
| `ink-2` | `canvas` | 6.86 | 10.41 | ≥ 4.5 |
| `ink-2` | `sunken` | 7.23 | 10.09 | ≥ 4.5 |
| `ink-3` | `window` | 5.50 | 6.43 | ≥ 4.5 |
| `ink-3` | `canvas` | 4.82 | 6.93 | ≥ 4.5 |
| `ink-3` | `sunken` | 5.08 | 6.72 | ≥ 4.5 |
| `ink-4` | `window` | 2.01 | 2.19 | decorative (ghost completion, disabled) |
| `accent-text` | `accent-soft` | 7.78 | 6.99 | ≥ 4.5 |
| `accent-text` | `window` | 8.97 | 8.59 | ≥ 4.5 |
| `accent-ink` | `accent` | 9.80 | 6.49 | ≥ 4.5 |
| `danger` | `danger-soft` | 4.98 | 5.55 | ≥ 4.5 |
| `danger` | `window` | 5.75 | 6.51 | ≥ 4.5 |
| `success` | `window` | 5.25 | 8.49 | ≥ 4.5 |
| `live-ink` | `live-b` | 9.80 | 9.80 | ≥ 4.5 |

`ink-4` is below 3:1 on purpose: it is used only for the ghost completion after the caret and for disabled hints, never for text the user must read (DESIGN.md, Colors). Category colors never carry meaning alone (always a label), so they are not in this table.
