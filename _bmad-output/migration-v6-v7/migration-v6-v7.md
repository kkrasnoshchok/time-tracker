---
type: migration
title: Time Tracker BMAD 6 to 7
status: draft
created: 2026-12-10
---

# Time Tracker: план миграции BMAD 6 → 7

Статус: **черновик к утверждению**. Перемещения, переписывание артефактов и коммиты не выполнялись. Исходная инструкция: `/Users/krasnoshchok/.agents/skills/bmod-method/migration-1.toml`. Каталог проекта: `/Users/krasnoshchok/projects/it/time-tracker`.

## Что уже сделано и резервная копия

Runtime обновлён отдельным действием через setup: версия глобальных модулей 7.2.1, `render_skill.py --require-version 2` работает через `uv run`. Устаревший `memlog.py`, удалённый при setup, восстановлен из неизменённого `HEAD`; пользовательские настройки и артефакты не удалялись. Исправление runtime — **не миграция**. Локальный `CLAUDE.md` всё ещё закрепляет BMAD 6: нельзя считать версии и инструкции согласованными.

Создана и проверена сравнением директорий резервная копия **`/Users/krasnoshchok/projects/it/time-tracker/.v6-v7-migration-backup-20261209-preplan/`**:
- `_bmad-after-repair/` — текущее состояние BMAD, включая локальные неотслеживаемые файлы;
- `_bmad-output-before-migration/` — все текущие плановые и реализационные артефакты, включая скрытые файлы;
- `pre-repair-git-head/_bmad/` — отслеживаемое состояние BMAD из `HEAD` до ремонта. Это не гарантирует сохранение каких-либо незакоммиченных изменений, существовавших до ремонта; тогда `git status --short` был пустым, игнорируемые файлы после ремонта сохранены отдельно.
- `.gitignore` внутри backup содержит `*`; резервную копию не коммитить и не удалять без решения пользователя.

## Конкретные источники — полный инвентарь обнаруженных файлов

### _bmad-output/planning-artifacts

- `_bmad-output/planning-artifacts/epics.md`
- `_bmad-output/planning-artifacts/ux-designs/ux-time-tracker-2026-11-01/.memlog.md`
- `_bmad-output/planning-artifacts/ux-designs/ux-time-tracker-2026-11-01/.working/category-palette.html`
- `_bmad-output/planning-artifacts/ux-designs/ux-time-tracker-2026-11-01/.working/font-and-surfaces-sf-vs-inter.html`
- `_bmad-output/planning-artifacts/ux-designs/ux-time-tracker-2026-11-01/.working/palette-paper-vs-material.html`
- `_bmad-output/planning-artifacts/ux-designs/ux-time-tracker-2026-11-01/DESIGN.md`
- `_bmad-output/planning-artifacts/ux-designs/ux-time-tracker-2026-11-01/EXPERIENCE.md`
- `_bmad-output/planning-artifacts/ux-designs/ux-time-tracker-2026-11-01/imports/duna-reference.md`

### _bmad-output/implementation-artifacts

- `_bmad-output/implementation-artifacts/deferred-work.md`
- `_bmad-output/implementation-artifacts/epic-1-context.md`
- `_bmad-output/implementation-artifacts/epic-1-retro-2026-11-02.md`
- `_bmad-output/implementation-artifacts/epic-2-context.md`
- `_bmad-output/implementation-artifacts/epic-2-retro-2026-11-04.md`
- `_bmad-output/implementation-artifacts/epic-3-context.md`
- `_bmad-output/implementation-artifacts/epic-3-retro-2026-11-05.md`
- `_bmad-output/implementation-artifacts/epic-4-context.md`
- `_bmad-output/implementation-artifacts/epic-4-retro-2026-11-07.md`
- `_bmad-output/implementation-artifacts/epic-5-context.md`
- `_bmad-output/implementation-artifacts/epic-5-retro-2026-11-08.md`
- `_bmad-output/implementation-artifacts/spec-1-1-category-tone-mapping-with-an-app-test-target.md`
- `_bmad-output/implementation-artifacts/spec-1-2-semantic-design-tokens.md`
- `_bmad-output/implementation-artifacts/spec-1-3-primary-button-ghost-button-and-card.md`
- `_bmad-output/implementation-artifacts/spec-1-4-input-field-badge-and-error-strip.md`
- `_bmad-output/implementation-artifacts/spec-1-5-category-dot-and-token-tones-on-existing-dots.md`
- `_bmad-output/implementation-artifacts/spec-1-6-token-guard-script.md`
- `_bmad-output/implementation-artifacts/spec-2-1-opaque-paper-panel-and-60px-field.md`
- `_bmad-output/implementation-artifacts/spec-2-2-category-token-in-the-typed-line.md`
- `_bmad-output/implementation-artifacts/spec-2-3-running-row-suggestion-rows-and-prompts.md`
- `_bmad-output/implementation-artifacts/spec-2-4-palette-verification-and-guard.md`
- `_bmad-output/implementation-artifacts/spec-3-1-journal-rows.md`
- `_bmad-output/implementation-artifacts/spec-3-2-day-header-with-total.md`
- `_bmad-output/implementation-artifacts/spec-3-3-dolgo-rule-and-note.md`
- `_bmad-output/implementation-artifacts/spec-3-4-stable-list-width-and-journal-guard.md`
- `_bmad-output/implementation-artifacts/spec-4-1-menu-bar-item-as-plain-text.md`
- `_bmad-output/implementation-artifacts/spec-4-3-long-in-the-popover-and-menu-bar-guard.md`
- `_bmad-output/implementation-artifacts/spec-5-1-tone-swatches-in-the-categories-tab.md`
- `_bmad-output/implementation-artifacts/spec-5-2-entry-detail-and-add-entry-sheet.md`
- `_bmad-output/implementation-artifacts/spec-5-3-categories-chrome-settings-and-remaining-errors.md`
- `_bmad-output/implementation-artifacts/spec-5-4-whole-app-guard-and-success-check.md`
- `_bmad-output/implementation-artifacts/spec-window-fixes-and-journal-hotkey.md`
- `_bmad-output/implementation-artifacts/sprint-status.yaml`

### _bmad-output/specs

- `_bmad-output/specs/spec-design-system/.memlog.md`
- `_bmad-output/specs/spec-design-system/SPEC.md`
- `_bmad-output/specs/spec-design-system/category-color-mapping.md`
- `_bmad-output/specs/spec-window-fixes-and-journal-hotkey/.memlog.md`
- `_bmad-output/specs/spec-window-fixes-and-journal-hotkey/SPEC.md`

Инвентарь исключает только `.DS_Store`; реальная резервная копия включает и её, если была. Всего учтены 8 плановых, 33 реализационных и 5 файлов в папках specs. Фактические пути перечислены выше, включая `.working` и `.memlog.md`.

## Предлагаемое назначение и маршруты

Предлагается единый локальный store внутри текущего репозитория, инициатива `_bmad-output/initiative-time-tracker/`, без создания отдельного репозитория и без переноса проекта. Slug — предложение; окончательные имена эпиков/планов фиксируются после сопоставления историй.

| Источник | Предлагаемое назначение / действие |
|---|---|
| `_bmad-output/planning-artifacts/epics.md` | архивировать неизменённым в `initiative-time-tracker/archive-v6/epics.md` после построения новой инициативы и пяти эпиков. |
| `_bmad-output/planning-artifacts/ux-designs/ux-time-tracker-2026-11-01/` | перенести целой папкой в `initiative-time-tracker/ux-time-tracker-2026-11-01/`, сохранить оба MD, `imports/`, `.working/` и `.memlog.md`; добавить router `ux-time-tracker-2026-11-01.md`, без перезаписи DESIGN/EXPERIENCE. |
| `implementation-artifacts/sprint-status.yaml` | архивировать неизменённым в `initiative-time-tracker/archive-v6/sprint-status.yaml` после переноса статусов и открытых action items. |
| `implementation-artifacts/epic-{1..5}-context.md` | сохранить неизменёнными в `initiative-time-tracker/archive-v6/` с прежними именами. |
| `implementation-artifacts/epic-{1..5}-retro-*.md` | каждому эпику его оригинал: `initiative-time-tracker/tickets/epic-<slug>/epic-<slug>-retrospective.md`, сохраняя исходные находки, вердикт и историю; точное переименование согласовать по таблице соответствий. |
| `implementation-artifacts/spec-N-M-*.md` | 20 фактических файлов сопоставить с исходной историей N.M, перенести в `initiative-time-tracker/tickets/epic-<slug>/tickets/story-<story-slug>-plan.md` как build records, сохраняя доказательства и историю. Один непривязанный к N.M `spec-window-fixes-and-journal-hotkey.md` разобрать отдельно. |
| `_bmad-output/implementation-artifacts/deferred-work.md` | перенести без переписывания в `initiative-time-tracker/deferred-work.md`; открытые action items дополнительно отразить в заметках инициативы, ничего не закрывать автоматически. |
| `_bmad-output/specs/spec-design-system/` | кандидат на перенос целой папкой в `initiative-time-tracker/spec-design-system/` с `SPEC.md`, `.memlog.md`, `category-color-mapping.md`; принадлежность сверить по ссылкам до утверждения. |
| `_bmad-output/specs/spec-window-fixes-and-journal-hotkey/` | кандидат на перенос целиком в `initiative-time-tracker/spec-window-fixes-and-journal-hotkey/` с `SPEC.md` и `.memlog.md`; отдельно сопоставить с `implementation-artifacts/spec-window-fixes-and-journal-hotkey.md`, не объединять молча. |
| `_bmad/custom/config.user.toml` | после утверждения записать `[core] active_initiative = "initiative-time-tracker"`; личный файл gitignored, копия сохранена. |
| `_bmad/custom/*.toml` и `.claude/skills/bmad-*` | сохраняются на месте; проверить ссылки и несовместимость старых overrides. Никакого удаления, очистки или изменения без отдельного согласования. |
| `CLAUDE.md`, `docs/`, `App/`, `AppTests/`, `Packages/`, `scripts/` | приложение и пользовательские данные не менять. `CLAUDE.md` отдельно указать как устаревшую инструкцию; изменения agent-context требуют отдельного точечного решения. |

Предлагаемые целевые эпики: `epic-quiet-category-colors-and-the-design-foundation`, `epic-palette-in-the-new-style`, `epic-journal-in-the-new-style-and-the-dolgo-note`, `epic-menu-bar-and-popover-in-the-new-style`, `epic-categories-entry-editing-settings-and-errors`. В каждом — `tickets/tickets.toml` и реальные записи. Идентификаторы 1–5 и номера историй сохранить в `v6_key`, текущий порядок сохранить.

### Особые проверки сопоставления

- В sprint-status отмечена 21 история: 6 + 4 + 4 + 3 + 4, все `done`; файлов `spec-N-M` найдено 20: **отсутствует spec 4-2**. До переноса выяснить наличие записи в истории и критериев в `epics.md`; не выдумывать baseline и не переписывать статус.
- Два идентификатора sprint-status написаны кириллицей (`3-3-долго...`, `4-3-долго...`), тогда как имена файлов используют `dolgo`/`long`. Сопоставлять по номеру и содержанию, не по строковому slug, проверить совпадения вручную.
- Текущий `sprint-status.yaml` содержит 35 action items с `done`, `open`, `in-progress`; перенести каждый открытый/текущий с владельцем и ссылкой, не терять историю. В ретро 5 есть более позднее авторское подтверждение визуального прохода и 13h сценария; VoiceOver остаётся открытым. Ретро сохранять с обоими выводами, не превращать `accepted-with-open-items` в полное подтверждение.
- Проверить `inputDocuments`, `sources`, `companions` и ссылки на каждый перемещаемый файл. Найдены ссылки вне store в `.claude/skills/bmad-spec/assets/headless-schemas.md` (примеры) и `.claude/skills/explain-change/SKILL.md` (поиск в `_bmad-output/specs/`); они в отчёте, не переписывать без отдельного решения. Возможно обнаружение других путей при полном поиске.

## Предварительный просмотр и проверки — запускать из корня проекта

Текущая резервная копия уже сделана; команды ниже показывают как её проверить и как собрать новый снимок при последующих изменениях. `git archive HEAD _bmad` не включает некоммиченные/игнорируемые файлы, поэтому не заменяет копирование живого каталога.

```sh
cd /Users/krasnoshchok/projects/it/time-tracker
git status --short
rg --files --hidden _bmad-output -g '!**/.DS_Store'
rg -n --hidden --glob '!.git/**' --glob '!_bmad-output/**' --glob '!_bmad/**' --glob '!.v6-v7-migration-backup-*/**' '_bmad-output/(planning-artifacts|implementation-artifacts|specs)' CLAUDE.md docs scripts .claude
uv run /Users/krasnoshchok/.agents/skills/bmad/scripts/knowledge.py --project-root "$PWD" --root /Users/krasnoshchok/.agents/skills --root /Users/krasnoshchok/.codex/skills
diff -rq _bmad-output .v6-v7-migration-backup-20261209-preplan/_bmad-output-before-migration
diff -rq _bmad .v6-v7-migration-backup-20261209-preplan/_bmad-after-repair
```

Если после снимка появились новые изменения, создать **новый** каталог с уникальной меткой и скопировать в него `cp -a _bmad` и `cp -a _bmad-output`; не перезаписывать текущий backup. Сравнить `diff -rq`, а внутри нового каталога создать `.gitignore` с `*`.

После утверждения: полное сопоставление каждой истории и статуса; создать отдельный migration record с таблицей source→target для **каждого** файла, критериев и источников; сохранить backup и выполнить миграционный guide строго по порядку. Он предусматривает коммиты этапов; их создание не выполнять, пока пользователь отдельно не согласовал коммиты. Любой конфликт или неоднозначность останавливает соответствующую часть, без удаления источника. Никакого push.

Финальная проверка после переноса: сравнить все пути и содержимое с backup по манифесту (с исключением документированных преобразований), убедиться что архивы неизменны, сверить все 21 истории и 5 эпиков, их `done` и 35 action items; `uv run _bmad/method/scripts/tickets.py --project-root "$PWD" status _bmad-output/initiative-time-tracker` должен завершиться успешно и показать полную структуру. Затем проверить живые ссылки, `git diff --stat`, `git status --short` и `git log --follow` для перемещённых отслеживаемых файлов. Выполнить **все** пункты checklist исходной `migration-1.toml`, результаты записать в migration record; отсутствующую историю 4-2 и baseline отдельно раскрыть.

## Решения для согласования

1. Подтвердить одну инициативу в этом репозитории и путь `initiative-time-tracker`; нет ли связанных BMAD-артефактов за пределами указанных папок?
2. Оба standalone specs принадлежат этой инициативе или оставить их на месте? Непривязанный `spec-window-fixes-and-journal-hotkey.md` — куда определить?
3. После полной таблицы соответствий и backup — подтвердить саму миграцию и отдельно разрешить требуемые руководством коммиты. До ответов никакие файлы не перемещаются.


## Полная таблица соответствия 21 истории

Источник названий и критериев — `_bmad-output/planning-artifacts/epics.md`; статусы — `_bmad-output/implementation-artifacts/sprint-status.yaml`. Сопоставление по номеру `N.M`, а не по написанию slug; это важно для 3.3 и 4.3. Все перечисленные `done` — исторические статусы, не новая проверка.

| История | Название из epics.md | Статус | Исходный build record |
|---|---|---|---|
| 1.1 | Category tone mapping with an App test target | done | `_bmad-output/implementation-artifacts/spec-1-1-category-tone-mapping-with-an-app-test-target.md` |
| 1.2 | Semantic design tokens | done | `_bmad-output/implementation-artifacts/spec-1-2-semantic-design-tokens.md` |
| 1.3 | Primary button, ghost button and card | done | `_bmad-output/implementation-artifacts/spec-1-3-primary-button-ghost-button-and-card.md` |
| 1.4 | Input field, badge and error strip | done | `_bmad-output/implementation-artifacts/spec-1-4-input-field-badge-and-error-strip.md` |
| 1.5 | Category dot and token; tones on existing dots | done | `_bmad-output/implementation-artifacts/spec-1-5-category-dot-and-token-tones-on-existing-dots.md` |
| 1.6 | Token guard script | done | `_bmad-output/implementation-artifacts/spec-1-6-token-guard-script.md` |
| 2.1 | Opaque paper panel and 60px field | done | `_bmad-output/implementation-artifacts/spec-2-1-opaque-paper-panel-and-60px-field.md` |
| 2.2 | Category token in the typed line | done | `_bmad-output/implementation-artifacts/spec-2-2-category-token-in-the-typed-line.md` |
| 2.3 | Running row, suggestion rows and prompts | done | `_bmad-output/implementation-artifacts/spec-2-3-running-row-suggestion-rows-and-prompts.md` |
| 2.4 | Palette verification and guard | done | `_bmad-output/implementation-artifacts/spec-2-4-palette-verification-and-guard.md` |
| 3.1 | Journal rows | done | `_bmad-output/implementation-artifacts/spec-3-1-journal-rows.md` |
| 3.2 | Day header with total | done | `_bmad-output/implementation-artifacts/spec-3-2-day-header-with-total.md` |
| 3.3 | «долго» rule and note | done | `_bmad-output/implementation-artifacts/spec-3-3-dolgo-rule-and-note.md` |
| 3.4 | Stable list width and Journal guard | done | `_bmad-output/implementation-artifacts/spec-3-4-stable-list-width-and-journal-guard.md` |
| 4.1 | Menu bar item as plain text | done | `_bmad-output/implementation-artifacts/spec-4-1-menu-bar-item-as-plain-text.md` |
| 4.2 | Popover in the design language | done | **нет файла** |
| 4.3 | «долго» in the popover and menu bar guard | done | `_bmad-output/implementation-artifacts/spec-4-3-long-in-the-popover-and-menu-bar-guard.md` |
| 5.1 | Tone swatches in the Categories tab | done | `_bmad-output/implementation-artifacts/spec-5-1-tone-swatches-in-the-categories-tab.md` |
| 5.2 | Entry detail and add-entry sheet | done | `_bmad-output/implementation-artifacts/spec-5-2-entry-detail-and-add-entry-sheet.md` |
| 5.3 | Categories chrome, Settings and remaining errors | done | `_bmad-output/implementation-artifacts/spec-5-3-categories-chrome-settings-and-remaining-errors.md` |
| 5.4 | Whole-app guard and success check | done | `_bmad-output/implementation-artifacts/spec-5-4-whole-app-guard-and-success-check.md` |

### История 4.2 — что установлено

- В `epics.md` есть полный текст и критерии истории «Popover in the design language»; в `sprint-status.yaml` она `done`.
- В `implementation-artifacts/` её отдельного spec-файла нет. Это же заранее задокументировано в `epic-4-retro-2026-11-07.md` (F1); есть контекст в `epic-4-context.md` и запись ревью в `deferred-work.md`, раздел `code review of story 4-2`.
- Ретро перечисляет пять исторических коммитов `764b3ab`, `f04c513`, `0807306`, `f18562e`, `31818b3`; в этой копии **ни один из пяти не доступен через `git cat-file`**. Доступный HEAD `e57d65d` — сводный коммит, отдельные первоначальные коммиты в этой локальной истории не подтверждены.
- Ретро epic 4 указывает, что отдельные результаты ручных критериев 4.2 не записаны, несмотря на статус `done`; не превращать отсутствие spec или ручной проверки в провал/успех задним числом. При миграции по инструкции нужен минимальный plan `done` с явным указанием отсутствующего build record, критерии — из `epics.md`, ссылки на ретро и deferred-work, без выдуманного baseline. Это предложение, не выполнено.

### Две standalone спецификации — установленная связь

1. `_bmad-output/specs/spec-design-system/SPEC.md` — канонический контракт дизайн-системы с `CAP-1..CAP-8`, сопровождается `category-color-mapping.md` и ссылается на `DESIGN.md`/`EXPERIENCE.md`. `_bmad-output/planning-artifacts/epics.md` прямо называет `SPEC.md` и `category-color-mapping.md` в `inputDocuments`: это документ-источник пяти дизайн-эпиков. Он должен остаться доступным и связанным с ними. Исторический документ, а не утверждённый новый дизайн v2.
2. `_bmad-output/specs/spec-window-fixes-and-journal-hotkey/SPEC.md` — контракт исправлений окон и горячей клавиши Journal; источник — `docs/superpowers/specs/2026-11-01-bmad-and-ui-roadmap-design.md`. Сопутствующий `_bmad-output/implementation-artifacts/spec-window-fixes-and-journal-hotkey.md` явно ссылается на этот SPEC в `context`, имеет `status: done` и записанный `baseline_commit: 638d29a9377bd99732980e23dcca4fc842bc0f81`. Это **связанный build record того же standalone work**, не независимая догадка. `epic-3-context.md` отдельно отмечает его как выполненную предшествующую работу и называет отложенные проверки hotkey glue. Точное положение в новой инициативе и статус записей согласовать; нельзя смешивать CAP этого контракта с историей 4.2.

Оба source SPEC сохранять с `.memlog.md`, а `spec-design-system` также с `category-color-mapping.md`; для window-fixes сохранить привязанный build record целиком. Пути назначения в основной таблице — предложения, пока не утверждены и не применены.


## Approval

2026-12-10: the user approved executing the prepared migration and local commits after review of their contents. Single repository and local store; preserve existing artifacts and backup. No push.
