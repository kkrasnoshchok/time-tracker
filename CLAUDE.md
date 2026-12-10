# Time Tracker (macOS)

Личный трекер времени: SwiftUI-приложение в menu bar + Dock, хоткей-палитра, SwiftData, экспорт CSV/SQLite.
Дизайн: `docs/application-design.md`. План: `docs/superpowers/plans/2026-10-18-time-tracker-v1.md`.

## Правила
- Swift 6 (язык Swift 6, строгая конкурентность), Xcode 27, macOS 26+. Бэкенда нет.
- Вся логика в пакете `Packages/TimeTrackerCore`; приложение (`App/`) только отображает состояние view-моделей. UI без бизнес-логики.
- TDD обязателен: сначала падающий тест (увидеть FAIL), потом код. Тесты проверяют поведение, без `sleep` и реального времени.
- «Сейчас» всегда через `TimeProvider`, `Date()` в логике запрещён. Время хранится в UTC.
- Идёт ли таймер, определяет только `end == nil`; одновременно не больше одной такой записи.
- Модели совместимы с CloudKit: значения по умолчанию, опциональные связи, без `@Attribute(.unique)`.
- Сторонний код (MCP, skills, пакеты) подключается после ручной проверки (cc-audit даёт много ложных срабатываний, на него не полагаться).
- Тонкий SwiftUI-код (связка вью с view-моделью) проверяется руками, логика выносится в чистые тестируемые хелперы; ревью не откладывает отсутствие тестов на такой код отдельным пунктом.
- Ручной проход по приложению (визуальный, VoiceOver, сценарии вроде «долго») делает автор один раз в конце эпика, не на каждую историю. История с ручным AC не блокируется на проход; результат записывается в ретро как «автор сообщил».
- Тема коммита называет историю: `feat(1-4): …`, `test(1-6): …`. Без этого `git_evidence.py` в ретро не привязывает коммиты к историям.
- Автор учит Swift (опыт JS/TS/React Native): после каждой задачи кратко объяснять новые концепции через аналогии с TypeScript/React.

## Процесс (spec-driven, BMAD)
- BMAD runtime: 7.2.1 (`core-tools` и `method`); для определения актуального порядка работы обращайся к установленному `bmad`. Конфигурация в `_bmad/`, перенесённые артефакты — в `_bmad-output/initiative-time-tracker/`. Навыки v6 в `.claude/skills/bmad-*` сохранены исторически; их полная совместимость с v7 не проверена. Некоторые имена совпадают с глобальными навыками v7; приоритет выбора в Claude Code не проверен, поэтому перед вызовом сверяй фактический путь загруженного навыка.
- Для выбора актуального workflow используй установленный `bmad`; прежняя цепочка v6 сохранена в архиве и не является инструкцией для новых задач.
- Superpowers остаётся набором отдельных навыков (TDD, отладка, ревью), но spec и планы пишем через BMAD. Старые спеки лежат в `docs/superpowers/`.
- Обновление BMAD: только осознанно, с пересмотром архива по правилу про сторонний код; внешние модули не ставим.
- Исторический `sprint-status.yaml` находится в архиве v6. Актуальный статус перенесённых задач проверяй инструментами установленного BMAD 7; открытые действия ретроспектив отдельно сохраняют свои статусы.
- Личные настройки BMAD (имя, язык) в `_bmad/custom/config.user.toml`, он в `.gitignore`.
- Дорожная карта: `docs/superpowers/specs/2026-11-01-bmad-and-ui-roadmap-design.md`.

## Команды
```bash
swift test --package-path Packages/TimeTrackerCore            # тесты логики
swift test --package-path Packages/TimeTrackerCore --filter X # один набор
xcodegen generate                                             # собрать TimeTracker.xcodeproj из project.yml
xcodebuild -scheme TimeTracker -destination 'platform=macOS' build | xcbeautify
xcodebuild test -scheme TimeTracker -destination 'platform=macOS'  # тесты приложения (App/), Core ими не покрыт
swiftlint
scripts/check-tokens.sh                                    # guard: нет hex/системных цветов/акцента/своих размеров шрифта во всём App/
scripts/test-check-tokens.sh                               # тесты guard на фикстурах
```
Guard сканирует весь `App/`; `scripts/token-guard-paths.txt` содержит одну строку `App`, исключения (слой токенов под `Design/` и `Support/CategoryTone.swift`) заданы в `check-tokens.sh`. Перед каждым коммитом guard запускает pre-commit хук `scripts/git-hooks/pre-commit`; после клона включи его: `git config core.hooksPath scripts/git-hooks`.
Перед тем как закончить UI-задачу, запусти `scripts/check-tokens.sh`. Коды выхода: 0 чисто, 1 нарушения (выводит `файл:строка`), 2 ошибка запуска. После любой правки guard или его паттернов запусти `scripts/test-check-tokens.sh`; новый паттерн сначала добавь в фикстуру и увидь FAIL. `App/Support/CategoryTone.swift` в списке не числится намеренно: его hex это ключи данных.
`TimeTracker.xcodeproj` не коммитится, его генерирует XcodeGen.

## MCP (project-local)
XcodeBuildMCP 2.7.0 (телеметрия Sentry выключена) и apple-docs-mcp 1.0.26, версии зафиксированы.
