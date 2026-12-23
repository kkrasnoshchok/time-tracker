# Бэклог v2

Записан 2026-11-14 со слов автора. v1 (эпики 1-5) закрыт. Это вход для `bmad-product-brief`, затем `bmad-prd` → `bmad-ux` → `bmad-architecture` → `bmad-create-epics-and-stories` (v2 начинается с эпика 6) → `bmad-sprint-planning`.

Статус: сырой бэклог автора, не бриф. Пункты можно добавлять и править.

## A. Баги (вне брифа, чинятся отдельно в параллельной сессии)

- A1. Popover из menu bar остаётся высоким после остановки таймера и показывает прозрачный фон.
- A2. Перезапись хоткеев работает плохо.

Бриф и PRD v2 эти два бага не описывают. Если исправление потребует дизайн-решения (например, высота popover), оно уходит в раздел C.

## B. Фичи

- B1. **Статистика.** Сейчас нет вообще. (В `application-design.md` это «Дашборды и аналитика (Swift Charts)», отложено из v1.)
- B2. **Гранулярный экспорт.** Сейчас нельзя настроить и выбрать, что экспортируется. Нужен выбор:
  - полей;
  - периода;
  - категорий;
  - формата (CSV или SQLite).

## C. Визуал и бренд (решается одним дизайн-решением)

- C1. Нет адаптации под light и dark theme. (В v1 тема только светлая; в `deferred-work.md` это «Future epic: dark theme», вместе с Palette-карточкой фиксированного светлого цвета и пунктами про каретку и выделение в dark mode.)
- C2. Premium feel: приятнее тема и дизайн, анимации, отзывчивость и качество инпутов.
- C3. Некрасивые нативные компоненты:
  - date/time select;
  - category select (открытый пункт D9 в `_bmad-output/implementation-artifacts/epic-5-retro-2026-11-08.md`);
  - search input.
- C4. Layout в целом и список карточек time entries: элементы ровные не по сетке, вылезают в разные стороны. Нужен намного лучше.
- C5. Брендинг: имя, иконка, более выразительные цвета.

## Открытые пункты v1, с которыми C и B пересекаются

Из `deferred-work.md`, `sprint-status.yaml` (action_items) и ретро эпика 5. Не решения, а контекст для брифа.

| Источник | Пункт | Касается |
|---|---|---|
| epic-5-retro D9 | Дизайн-сессия по нативным `Picker`/`DatePicker` и двойному скроллу в Entry detail и add-sheet | C3, C4 |
| epic-5-retro D9 | Tone mapping и правило «долго» в Core; первый свободный тон для категорий, созданных в Palette (`PaletteViewModel.categoryColors` всё ещё яркие hex) | C5, B1 |
| deferred-work (5-2) | Высота Entry detail и add-sheet больше окна по умолчанию: двойной скролл | C4 |
| deferred-work (3-2) | Dark theme как будущий эпик; Palette в фиксированном светлом | C1 |
| deferred-work (2-1) | Каретка, выделение, разделитель в фиксированной светлой карточке при системном dark mode | C1 |
| epic-5-retro D8 | `Color(hex:)` падает в системный `.gray` на кривом hex, нет теста | C5 |
| epic-5-retro D3 / epic-4 C3 | VoiceOver не пройден (меню bar item, popover, recorder хоткея, ErrorStrip) | C2, A2 |
| epic-2 A5 | `mutingTags` в чистый хелпер, разнести `PaletteView` (266 строк) | C2 |
| deferred-work (3-3/3-4) | VoiceOver на выборе строки Journal; стрелки в списке; ширина detail 400pt | C4 |
| EXPERIENCE.md, Open items | Хоткей или команда «остановить таймер»; «stop now» в Entry detail | вне v2-бэклога, не выбрано |

## Конфликты с принципами v1 (нужно решение в UX-шаге)

`DESIGN.md` и `EXPERIENCE.md` v1 запрещают то, что просит раздел C:

- «Light theme only» (C1).
- «Banned: bounce or spring animation… motion only functional» и «nothing loud» (C2).
- «No blue, green or red accent, no chroma outside eight category tones» (C5, «более выразительные цвета»).
- Нативные `Picker`/`DatePicker` оставлены намеренно как не-цель v1 (C3).

Эти пункты v2 меняют, а не дополняют дизайн-систему. Решается в `bmad-ux` (обновление `DESIGN.md` и `EXPERIENCE.md`).

## Не забыл ли что-то

Пока не заполнено: уточняется в конце сессии брифа.
