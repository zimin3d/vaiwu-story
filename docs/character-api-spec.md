# Character Server API Contract (`vaiwu-story`)

Клиент `scripts/character_api_client.gd` подключается к вашему серверу по `api_base_url` (настраивается в **Настройках** игры, по умолчанию `http://192.168.0.176:8000`).

## 1. Список персонажей: `GET /api/characters`

Ответ (`200 OK`, `application/json`):

```json
{
  "characters": [
    {
      "slug": "mira",
      "name": "Мира",
      "role": "Лёд • Лучник",
      "weapon": "Ледяной Лук",
      "spd": "Быстр.",
      "atk": 42,
      "hp": 225,
      "atb_rate": 0.34,
      "atk_dur": 0.56,
      "idle_fps": 8.0,
      "foot_y": 190.0,
      "color": "#4dc8ff",
      "ult": "ЛЕДЯНОЙ ДОЖДЬ!",
      "portrait_url": "/assets/mira/portrait.png",
      "idle_urls": [
        "/assets/mira/idle_00.png",
        "/assets/mira/idle_01.png"
      ],
      "attack_urls": [
        "/assets/mira/attack_00.png",
        "/assets/mira/attack_01.png"
      ]
    }
  ]
}
```

## 2. Скачивание и локальный кэш

Все скачанные персонажи сохраняются на устройстве в `user://dlc_characters/<slug>/`:
- `manifest.json`
- `portrait.png`
- `idle_00..07.png`
- `attack_00..07.png`

После загрузки персонаж сразу открывается в Кодексе, доступен в Кузнице и во всех 3 режимах боя даже без интернета.
