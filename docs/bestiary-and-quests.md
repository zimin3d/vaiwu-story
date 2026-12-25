# Бестиарий, Локации и Квесты Гильдии (Ранги F–S) — Vaiwu Story

Единый справочник монстров, боевых локаций и квестов Гильдии Наёмников с привязкой к 3 городам и готовыми промптами для генерации на локальном ComfyUI (`Qwen Image 2.1`, ¾ вид сбоку вправо для монстров и 21:9 панорама для локаций).

---

## Регион 1 — Окрестности Деревни Оукхейвен (Ранги `F` и `E`)

| Локация | Монстры | Квесты Гильдии (Ранг / Тип боя) | Стихия / Слабость |
|---|---|---|---|
| **Солнечная опушка** | Зелёный слайм *(готов)*, Дикий кабан | `[F]` **Зачистка опушки** (Выживание) | Огонь / Ветер |
| **Гоблинская роща** | **Гоблин-налётчик**, **Гоблин-лучник**, **Вожак гоблинов** | `[F]` **Налёт гоблинов у моста** (Сюжет + 3D-бой) | Огонь |
| **Паучий овраг** | **Лесной паук**, **Ядовитый прядильщик**, Летучая мышь *(готова)* | `[E]` **Паутина в овраге** (Выживание / 3D-бой) | Огонь / Свет |
| **Волчья тропа** | **Серый волк**, **Альфа-волк** | `[E]` **Охота на вожака стаи** (Дуэль 1-на-1) | Огонь / Земля |

---

## Регион 2 — Земли Города Валден (Ранги `D`, `C` и `B`)

| Локация | Монстры | Квесты Гильдии (Ранг / Тип боя) | Стихия / Слабость |
|---|---|---|---|
| **Забытый склеп** | **Скелет-мечник**, **Скелет-маг**, Призрачный огонёк | `[D]` **Упокоить нежить в склепе** (Командный 3D-бой) | Свет / Огонь |
| **Древние руины** | Каменный голем *(готов)*, **Мимик-сундук**, **Рунический страж** | `[D]` **Сокровища древних руин** (3D-бой) | Вода / Земля |
| **Болото Туманов** | **Болотный тролль**, **Гигантский паук**, Ядовитая слизь | `[C]` **Зачистка туманной топи** (Выживание) | Огонь / Ветер |
| **Форт Орков / Арена** | **Орк-берсерк**, **Огр-громила** | `[C]` **Вызов берсерка на Арене** (Дуэль)<br>`[B]` **Штурм орочьего форта** (3D-Босс) | Вода / Тьма / Свет |

---

## Регион 3 — Рубежи Столицы Соларис (Ранги `A` и `S`)

| Локация | Монстры | Квесты Гильдии (Ранг / Тип боя) | Стихия / Слабость |
|---|---|---|---|
| **Огненный перевал** | **Огненная виверна**, **Обсидиановый элементаль**, Адская гончая | `[A]` **Прорыв через Огненный перевал** (Выживание / 3D-бой) | Вода / Лёд |
| **Цитадель Бездны** | **Тёмный рыцарь**, **Древний Дракон (Босс)**, **Владыка Бездны (Босс S)** | `[A]` **Осада Древнего Дракона** (3D-Босс)<br>`[S]` **Испытание Владыки Бездны** (3D-Босс S) | Свет / Командная ульта |

---

## Первая очередь генерации на ComfyUI (`Qwen Image 2.1`, ¾ вид сбоку ВПРАВО)

Все монстры генерируются строго с `3/4 side view facing right, isolated on pure solid flat #FFFFFF white background, clean cel-shaded anime JRPG game sprite like Konosuba, no shadow, no floor, no text`:

1. `monster_goblin_side.png` — *Cute mischievous green goblin raider holding a rusty dagger and small wooden shield, pointy ears, leather vest, 3/4 side view facing right*
2. `monster_spider_side.png` — *Stylized purple-black fantasy forest spider monster with glowing emerald eyes and furry legs, ready to pounce right, 3/4 side view facing right*
3. `monster_wolf_side.png` — *Fierce anime fantasy silver-grey dire wolf monster with glowing amber eyes, snarling and lunging right, 3/4 side view facing right*
4. `monster_skeleton_side.png` — *Anime fantasy skeleton warrior monster wearing battered iron helmet, holding notched sword and round shield, glowing blue eye sockets, 3/4 side view facing right*
5. `monster_orc_side.png` — *Bulky green-skinned fantasy orc berserker monster with tusks and shoulder pauldron, swinging a heavy iron axe right, 3/4 side view facing right*
6. `monster_wyvern_side.png` — *Fierce crimson winged fantasy wyvern drake monster hovering in mid-air with glowing magma chest, breathing sparks to the right, 3/4 side view facing right*

### Новые 21:9 панорамные локации для 3D-арены (`1664×704`)
1. `party_bg_goblin_camp_pano.png` — Гоблинская роща с деревянным частоколом и кострами
2. `party_bg_spider_ravine_pano.png` — Паучий овраг с гигантской светящейся паутиной между скал
3. `party_bg_crypt_pano.png` — Забытый каменный склеп с синими факелами и колоннами
4. `party_bg_swamp_pano.png` — Болото Туманов со светящимися грибами и старыми корнями
