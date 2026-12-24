# AGENTS.md — Единые правила разработки Vaiwu Story

Этот документ обязателен к прочтению для всех ИИ-агентов и инструментов, работающих над репозиторием **`vaiwu-story`**: **Antigravity**, **OpenCode** и **DeepSeek Harness**.

---

## 1. Стек и карта архитектуры

- **Движок:** Godot 4.3 (`GL Compatibility` renderer, ориентация Landscape `1920×1080`, `canvas_items` + `expand`).
- **Целевая платформа:** Android (`arm64-v8a`, пакет `su.neit.vaiwu.story`), тестирование на реальном планшете по `adb`.
- **CI/CD:** GitHub Actions (`.github/workflows/build-android.yml`, контейнер `barichello/godot-ci:4.3`) — импорт проекта, headless-тесты, сборка `vaiwu-story.apk`, автопубликация GitHub Release по тегу `v*`.

### Структура репозитория
- `project.godot`, `export_presets.cfg` — конфиг проекта, Autoload (`GameState`), настройки экспорта Android.
- `scenes/main.tscn` — корневая сцена запуска (`Main` → `scripts/main_controller.gd`).
- `scripts/game_state.gd` — Autoload `GameState`: база героинь (`HERO_DB` / `hero_db`), карта Главы 1 (`CHAPTER1_NODES`, `CHAPTER1_EDGES`), экономика, тиры городов, сохранения (`user://save_0..5.json`), загрузка DLC (`user://dlc_characters/`).
- `scripts/main_controller.gd` — UI-навигация и все не-боевые экраны: Главный экран, Сохранения/Загрузка, Кодекс персонажей, Настройки, Карта путешествия, Города (Лавка/Кузница/Таверна), Сюжетные диалоги, UI загрузки персонажей по API.
- `scripts/battle_3d_party.gd` — Командный Псевдо-3D бой (`Node3D`, `Camera3D`, `Sprite3D`, 170° панорама, 3D-пол, силуэтные тени, KonoFan Cut-In ульты).
- `scripts/battle_survival.gd` — Режим Выживания (2D-арена с уклонением и автоатакой).
- `scripts/battle_duel.gd` — Режим Дуэли 1-на-1 (пошаговый бой с блоком, ультой и зельями).
- `scripts/character_api_client.gd` — HTTP-клиент загрузки персонажей с внешнего API (`GET /api/characters` + валидация безопасности и локальный кэш).
- `tests/run_tests.gd` — Headless-набор юнит-, регрессионных и security-тестов (`SceneTree`).
- `scripts/verify.ps1` + `scripts/check_project.py` — Единый локальный/CI Quality Gate.
- `assets/` — `backgrounds/`, `floors/`, `map_nodes/`, `particles/`, `portraits/`, `sprites/`, `ui/`.
- `docs/` — каноничные шаблоны генерации ассетов на ComfyUI (`character-asset-prompt-template.md`, `battle-animation-generation-template.md`, `location-art-prompt-template.md`) и контракт API (`character-api-spec.md`).

---

## 2. Сборка, запуск и проверка одной командой

### Единый Quality Gate (обязателен перед сдачей любой задачи)
```powershell
powershell -ExecutionPolicy Bypass -File scripts/verify.ps1
```
Дополнительные режимы:
- Если локально установлен Godot 4.3 (`godot` в `PATH` или `$env:GODOT_BIN`), скрипт автоматически выполнит `godot --headless --import --quit`, `--check-only` и `godot --headless --script res://tests/run_tests.gd`.
- Чтобы дополнительно проверить прохождение GitHub Actions CI для текущей ветки (реальные Godot-тесты + сборка `vaiwu-story.apk`):
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/verify.ps1 -CheckCI
  ```

### Сборка релиза
Релиз собирается в GitHub Actions автоматически при пуше тега `vX.Y.Z` (после зелёного прохождения `tests/run_tests.gd`).

---

## 3. Жёсткие стандарты качества

1. **Запрет на костыли и «заглушки»:**
   - Никаких `maxf(15.0, hp)` вместо честной обработки поражения, никаких «магических» `sleep` для обхода гонок, никаких удалённых или ослабленных тестов ради зелёного CI.
   - На каждый исправленный баг добавляется регрессионный тест в `tests/run_tests.gd`.
2. **Единый стиль GDScript (Godot 4.3):**
   - Отступы — только **табы** (`\t`).
   - Всегда указывать **явные типы** при извлечении значений из `Dictionary` / `Array` (`var name: String = String(d["name"])`, а не `var name := d["name"]`), иначе `godot --check-only` упадёт с `Cannot infer the type`.
   - Использовать `GameState.hero_db` и `GameState.hero_order` (не константы `HERO_DB` / `HERO_ORDER` напрямую в UI/боях), чтобы скачанные по API персонажи работали везде одинаково.
   - В скриптах, которые импортируются в `tests/run_tests.gd`, к Autoload обращаться безопасно (`get_node_or_null("/root/GameState")`) либо передавать состояние параметром.
3. **Производительность и FPS (Android):**
   - Не аллоцировать и не загружать текстуры с диска внутри `_process(delta)` — кэшировать при `_ready()` или смене состояния.
   - Освобождать временные узлы (`queue_free()`) при завершении боя, диалога или эффекта (`_float_texts`, частицы, пули).
4. **Обработка ошибок и безопасность:**
   - Любые данные из `user://save_*.json` и внешнего API считать недоверенными: проверять типы (`typeof`), диапазоны (`clampi` / `maxi`), схемы URL (`http://` / `https://`), `slug` (`^[a-z0-9_-]{1,32}$`), размер (`<= 4 MB`) и валидность PNG/WebP буфера.
5. **UI и адаптивность:**
   - Весь UI строится на anchors/контейнерах (`PRESET_FULL_RECT`, `HBoxContainer`, `VBoxContainer`, `GridContainer`) и проверяется на `16:9`, `16:10` и `20:9`.
   - Для границ экрана в геймплее использовать `get_viewport_rect().size` с фолбэком `Vector2(1920, 1080)`, никогда не полагаться на `Control.size` на первом кадре.
   - На фоновых картинках текст обязан иметь контрастную подложку.
6. **Кодировки скриптов (Windows 10 / PowerShell 5.1):**
   - `.ps1` с кириллицей сохранять строго в **UTF-8 с BOM + CRLF**.
   - `.bat` / `.cmd` — строго **pure ASCII + CRLF без BOM** (при необходимости `chcp 65001 >nul`).
7. **Генерация артов (ComfyUI `http://192.168.0.176:8188/`):**
   - Персонажи: `docs/character-asset-prompt-template.md` и `docs/battle-animation-generation-template.md`.
   - Локации/города (45° изометрия): `docs/location-art-prompt-template.md`.

---

## 4. Правило изоляции и конвейер работы агентов

**Ни один агент не коммитит фичи напрямую в `main` без прохождения `verify.ps1` и ревью.**

Каждая задача из `TASKS.md` выполняется в отдельной ветке и отдельном `git worktree`:
- Ветка: `feat/T-XX` (или `fix/T-XX`)
- Папка worktree: `..\vaiwu-story-wt-T-XX`

### Цикл из 4 шагов (подробности в `WORKFLOW.md`)
1. **Постановка (`Antigravity`):** выбирает 1–3 задачи из `TASKS.md`, уточняет критерий готовности (DoD), переводит статус в `IN_PROGRESS`.
2. **Реализация (`OpenCode` в отдельном `git worktree`):** реализует задачу в ветке `feat/T-XX`, добавляет тесты в `tests/run_tests.gd`, прогоняет `scripts/verify.ps1`, коммитит и переводит задачу в `IN_REVIEW`.
3. **Независимое ревью (`DeepSeek Harness`):** проверяет `git diff main..feat/T-XX` на логику, edge-case'ы, утечки, производительность и соответствие DoD. **Запрещено молча переписывать всё с нуля** — только конкретный список замечаний с указанием файла и строки.
4. **Приёмка (`Antigravity`):** проверяет исправления, запускает `scripts/verify.ps1` + CI / живую проверку на планшете, мержит в `main`, удаляет worktree и обновляет статус задачи на `DONE` в `TASKS.md`.
