# WORKFLOW.md — Совместный конвейер Antigravity + OpenCode + DeepSeek Harness

Этот файл описывает точный протокол совместной работы трёх агентов над **`vaiwu-story`**, чтобы каждый делал свою сильную часть работы без конфликтов веток и регрессий.

---

## Распределение ролей

| Агент | Роль | Что делает | Что НЕ делает |
|---|---|---|---|
| **Antigravity** | Техлид / Архитектор / QA | Ставит задачи из `TASKS.md`, уточняет DoD, генерирует арты (ComfyUI), проверяет игру вживую на планшете, мержит в `main`, выпускает релизы | Не оставляет `main` в сломанном состоянии |
| **OpenCode** | Исполнитель (Code & Tests) | Работает строго в отдельном `git worktree` (`feat/T-XX`), пишет код и автотесты, прогоняет `scripts/verify.ps1`, исправляет замечания ревью | Не коммитит напрямую в `main`, не меняет несвязанные задачи |
| **DeepSeek Harness** | Независимый ревьюер | Анализирует `git diff main..feat/T-XX`, ищет баги, edge-case'ы, утечки памяти, проблемы баланса и нарушения `AGENTS.md` | Не переписывает проект с нуля, не вносит несогласованные правки молча |

---

## Пошаговый цикл одной задачи (`T-XX`)

### Шаг 1. Постановка (Antigravity)
1. Выбираем 1–3 независимые задачи из `TASKS.md` (сначала `P0`, затем `P1`, `P2`, `P3`).
2. Проверяем/уточняем **DoD** и меняем статус задачи в `TASKS.md` на `IN_PROGRESS`.
3. Создаём изолированный `git worktree` от актуального `main` одной командой:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/new_task_worktree.ps1 -TaskId T-01
   ```

### Шаг 2. Реализация (OpenCode)
Запускаем OpenCode внутри папки `..\vaiwu-story-wt-T-01` со стандартной задачей:
> Прочитай `AGENTS.md` и задачу `T-XX` из `TASKS.md`. Реализуй её минимальными, чистыми изменениями в текущей ветке `feat/T-XX`, добавь регрессионный тест в `tests/run_tests.gd` и прогони `powershell -ExecutionPolicy Bypass -File scripts/verify.ps1`. Сделай осмысленный коммит.

После успешного `verify.ps1` переводим статус задачи в `IN_REVIEW`.

### Шаг 3. Независимое ревью (DeepSeek Harness)
Запускаем скрипт ревью одной командой (требуется `DEEPSEEK_API_KEY` в окружении или файле `.env`):
```powershell
powershell -ExecutionPolicy Bypass -File scripts/deepseek_review.ps1 -BaseBranch main -TargetRef feat/T-01 -TaskId T-01
```
Отчёт автоматически сохраняется в `reviews/review_T-01_*.md` и возвращает код `2`, если DeepSeek выдал `REQUEST_CHANGES`.

Если есть замечания — OpenCode исправляет их в той же ветке `feat/T-01` и повторно прогоняет `scripts/verify.ps1`.

### Шаг 4. Приёмка и мёрж (Antigravity)
1. Проверяет `scripts/verify.ps1` и прохождение CI (`Build Vaiwu Story APK`).
2. При UI/геймплейных изменениях ставит APK на планшет по `adb` и снимает скриншот для визуальной проверки.
3. Мержит ветку в `main` и удаляет временный worktree одной командой (затем обновляет статус задачи на `DONE` в `TASKS.md` и пушит `main`):
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/merge_task.ps1 -TaskId T-01 -Summary "<краткое описание>"
   git push origin main
   ```
