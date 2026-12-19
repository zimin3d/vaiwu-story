# Каноничный шаблон генерации локаций, деревень и городов (ComfyUI)

Этот документ фиксирует утверждённый визуальный стиль, угол камеры и параметры ComfyUI для генерации всех мирных локаций (деревень, городов, столиц, дворов) и их вариаций по времени суток в **Vaiwu Story**.

---

## 1. Параметры ComfyUI (RTX 3060 12 GB)

- **Модель (UNET):** `qwen_image_2.1_int8_convrot.safetensors`
- **CLIP:** `qwen3vl_8b_int8_convrot.safetensors` (`type = qwen_image`)
- **VAE:** `qwen_image_2.1_vae_bf16.safetensors`
- **Размер:** `1280×720` (`EmptySD3LatentImage`)
- **Сэмплер:** `euler` / `simple`, `steps = 18`, `cfg = 4.0`

---

## 2. Фирменный ракурс и стиль («Изометрический двор JRPG 45°»)

Ключевые правила, которые дают тот самый уютный, цельный и «игровой» вид (как у стартовой деревни `town_village_bg.png`):
- **Камера:** высокий ¾ изометрический ракурс сверху-сбоку (~45°), взгляд сверху на открытую центральную площадь/двор.
- **Композиция:** открытое пространство по центру (грунтовая дорога или мостовая), здания и лавки аккуратно обрамляют края экрана (слева, справа, сверху), в нижнем углу — характерный ориентир (колодец в деревне, каменный фонтан в городе).
- **Без горизонта и неба:** `no horizon sky` — это гарантирует, что кадр всегда остаётся изометрической локацией, а не фронтальной картинкой.
- **Без людей:** `no people, no characters, no villagers` — чтобы можно было свободно расставлять поверх игровых персонажей и UI.

---

## 3. Базовый шаблон промпта (Text-to-Image, День)

```text
High-angle 3/4 isometric top-down anime JRPG <LOCATION_TYPE> courtyard/plaza (45-degree overhead camera looking down, open central square framed by buildings around the edges), <ARCHITECTURE_AND_PROPS>, warm golden afternoon sunlight, vibrant hand-painted cel-shaded JRPG game background, lush stylized foliage, no horizon sky, no people, no characters, no text
```

**Negative prompt:**
```text
sky, horizon, eye-level perspective, people, characters, villagers, text, watermark, UI, modern buildings, blurry
```

---

## 4. Вариации времени суток (img2img от дневного эталона)

Чтобы здания, дороги и пропсы остались **на тех же самых местах**, а изменилось только освещение, тени и свет в окнах, используем `LoadImage` (дневной эталон) → `VAEEncode` → `KSampler` на `Qwen Image 2.1`:

| Время суток | `denoise` | Подстановка освещения |
|---|---|---|
| **Утро (`morning`)** | `0.42` | `crisp fresh early morning sunrise, soft cool pastel blue morning shadows and delicate pale pink-gold dawn sunlight streaming from upper left, morning dew on grass` |
| **Вечер (`evening`)** | `0.48` | `rich warm sunset evening twilight, deep amber-orange and violet dusk shadows, warm glowing golden lantern light shining from windows and stalls` |
| **Ночь (`night`)** | `0.56` | `peaceful starry night, deep indigo-blue moonlight casting soft cool shadows across the plaza, bright warm golden light glowing from windows, lit hanging lanterns and softly glowing fireflies` |
