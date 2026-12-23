---
title: "Product Brief: Time Tracker v2"
status: ready-for-prd
created: 2026-12-03
updated: 2026-12-06
inputs:
  - docs/v2-backlog.md
  - docs/application-design.md
  - _bmad-output/planning-artifacts/ux-designs/ux-time-tracker-2026-11-01/DESIGN.md
  - _bmad-output/planning-artifacts/ux-designs/ux-time-tracker-2026-11-01/EXPERIENCE.md
  - _bmad-output/planning-artifacts/epics.md
  - _bmad-output/implementation-artifacts/deferred-work.md
  - _bmad-output/implementation-artifacts/epic-5-retro-2026-11-08.md
---

# Product Brief: Time Tracker v2

`[ASSUMPTION]` marks an inference that needs the author's confirmation. `[OPEN]` marks a question still unanswered.

## Executive Summary

Time Tracker is a personal macOS time tracker (menu bar, Dock, global-hotkey palette, SwiftData). v1 (epics 1-5) made it work and gave it a quiet paper-toned design. After a month of daily use the author wants three things from v2: to *see* where the time went, to export exactly the slice they need, and to use an app that is a pleasure to look at and open. Smaller additions (a stop-timer command, a "still working?" reminder) address forgotten timers.

v2 is still a tool for one user. Onboarding, localization and release polish are v3. The visual change is the largest part of v2 and reverses several v1 design rules, so it is stated as a decision in this brief rather than left to the UX step.

## The Problem

1. **No view of progress.** Every entry is recorded, but the only summary is the day total in the Journal. The author cannot see average recorded time on weekdays vs weekends, time per category per day or week, or the days and hours with the least recorded time, other than by exporting and analyzing outside the app.
2. **Export is all or nothing.** The author exports every week, always gets all data, and trims it by hand before pasting the CSV into a chat with a model for analysis.
3. **The look is not good enough to want to open.** The v1 direction itself (quiet, pale, near-achromatic) reads as boring. Theme support is incomplete (light only; the system dark mode makes parts of the app fall out of the theme). Native pickers (date/time, category) and the search input look out of place, and the Journal's rows and layout do not sit on a grid.
4. **Forgotten timers.** There is no hotkey to stop a running timer, and nothing asks whether the user is still on the task. A timer left running for hours is fixed by hand in the Journal.

## What v2 Delivers

**Statistics** (new). Answers four questions visually: average recorded time per day split by weekday and weekend; time per category per day and per week; the periods with the least recorded time; progress over time. "Focus" means all recorded time: the author records only focused intervals (no "rest" entries), and later splits categories into work and other. No new focus flag in the data model. An empty hour on a chart cannot tell "not focused" from "forgot to start the timer"; accepted. How many statistics pages there are, what they show and how they look is decided together with the app's navigation in the UX step (see the design decision). `[OPEN]` period options, and whether progress needs a target or only a comparison with the previous period.

**Granular export** (extends v1). The user chooses fields, period and categories, with quick picks (today, this week, last week). The last selection is remembered, so "last week, as always" takes two clicks. The author pastes the result into a chat with a model, so "copy to clipboard" sits next to "save file", in a chosen text format (Markdown, plain text or CSV). `notes` are needed, `tags` are rarely used. The SQLite export option is removed (author: not needed as an export option).

**Stop-timer command** (new, from the open item in EXPERIENCE.md): a hotkey or palette command to stop the running timer. Together with it, an "overlong" warning icon in the menu bar item, next to the existing «долго» note in the popover and Journal.

**"Still working on this?" reminder** (new). While a timer runs, a system notification asks whether the user is still on the task after an activity milestone (for example 2 hours). The interval is configurable in Settings. It reverses the v1 ban on notifications. `[ASSUMPTION]` it is opt-in and its prompt offers "continue" and "stop". `[OPEN]` for the PRD: whether it repeats at each interval, what "stop" records as the end time (now, or the last confirmed moment), and whether the menu bar warning icon is still needed beside it. The fixed 8-hour «долго» note stays.

**One design decision** (see next section).

## The Design Decision

v2 replaces the v1 design direction. Reversed from v1: light-only theme; the "nothing loud" and no-chroma-outside-category-tones rule; "motion only functional"; native pickers. Kept from v1: the **no "AI feel"** rule (no glow, sparkle, chatty microcopy), the semantic token approach, the keyboard-first palette, the token guard script.

What it must achieve:
- **Light and dark** theme, complete: no surface, caret, selection or divider left in a fixed light color.
- **Premium feel:** polished animation, responsiveness and input quality (including the search field). The author's taste anchors are Things 3 and CleanMyMac (MacPaw): polished in meaning and in design, simple, nothing superfluous, a smile on use. Things 3 leads on refinement; beautiful animation and accent colors are added on top. CleanMyMac's gradients and saturated color stay a reference for mood only, because the no-AI-feel rule is kept.
- **Navigation and pages.** The author dislikes the current Entries / Categories tabs. The UX step redesigns the app's information architecture: which pages exist (Journal, Categories, Statistics, Export, Settings), how one moves between them, and how each looks.
- **Custom components** instead of native look for date/time, category select and search (epic-5 retro D9).
- **Real layout grid** for the whole app and for the time-entry cards (alignment, spacing, no elements poking out; the double scroll in Entry detail and the add sheet goes away).
- **More expressive color:** an accent color is expected. `[OPEN]` whether category tones also get brighter.
- **Brand:** name and icon. `[ASSUMPTION]` this is the first item to move to v3 if scope runs over, because for a single user it carries little value now.

The author will look for the design-system reference themselves; the UX step receives the direction above and 2-3 reference links.

## Who This Serves

One user: the author, a developer, who records focused work all day with a keyboard-first flow, reviews the day in the Journal and analyzes the week with a model. Success for them: record without friction, see the picture at a glance, take a clean export.

## Success Criteria

- The four statistics questions are answered in the app without exporting.
- An export for a chosen period and fields takes no manual trimming.
- A timer left running is caught by the stop command or the reminder before it reaches a full day.
- Both themes show no element that is out of theme (checked by one manual pass at the end of the epic, per project rule).
- The app is pleasant to open and use: easy to record, nice to look at. This is a taste check by the author, not a metric.

## Scope

**In v2:** statistics, granular export (save file or copy to clipboard) with remembered selection, stop-timer command, overlong menu bar icon and the configurable reminder, the first-free-tone rule for categories created in the palette, the design decision above (themes, components, layout grid, color, navigation) and brand `[ASSUMPTION: last in line]`. New Core work: statistics aggregation and export selection logic; the «долго» rule moves to Core only if statistics needs it (a forgotten 13-hour timer would skew the averages).

**Out of v2:** the two bugs (A1 popover height/transparency, A2 hotkey reassignment), fixed separately in `spec-v2-popover-and-hotkey-bugs`; onboarding, localization, release preparation (v3); CloudKit sync; automatic app tracking; the VoiceOver pass (done before the v3 release); "focus" flag on categories. The tone mapping stays in `App/`.

**Order of work** `[ASSUMPTION]`: design system v2 (direction, both themes, tokens, components) → existing screens moved onto it, including the grid → statistics and export built directly in the new style → brand. Stop-timer command can run in parallel, it does not depend on the design.

## Vision

v3 prepares the app for release to other people: onboarding, localization, VoiceOver, a final name and icon. v2 should leave a design system and data views solid enough that v3 adds polish and packaging, not rework.
