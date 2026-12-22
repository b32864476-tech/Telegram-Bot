# Brainrot Pet Simulator: как запустить

1. Скачай `BrainrotPetSim.rbxl` и открой в Roblox Studio.
2. Опубликуй: **File → Publish to Roblox**.
3. **Game Settings → Security**: включи **Enable Studio Access to API Services** (сохранения и лидерборды) и **Allow Mesh / Image APIs** (без этого модели и иконки в опубликованной игре не построятся).
4. **Game Settings → Avatar**: тип аватара **R6**.
5. Нажми **Play**. Коды для проверки: `RELEASE`, `BRAINROT`, `LUCKY`, `STUDS`.

## Донат
Создай пассы и товары на странице игры (Creator Dashboard → Monetization) и впиши номера вместо `id = 0` в `ReplicatedStorage/Shared/Config` (`Passes` и `Products`). Пока стоит 0, кнопка пишет "Soon".

## Музыка и звуки
Работают сразу: спокойная музыка и эффекты взяты из официальной библиотеки Roblox (APM Music, Pro Sound Effects, набор звуков Roblox UI), их можно использовать в любой игре. Свои номера можно вписать в `Config`: `Music`, `MusicVolume`, `Sounds`. В папке `audio/` лежат запасные файлы, сделанные для этой игры.

## Размер персонажа
`Config.BodyScale`: 1.5 сейчас, 1 это обычный размер Roblox.

## Сколько длится игра
Около 20 часов до последней зоны. Миры открываются за монеты: 2-й 75M (≈3,5 ч), 3-й 750B (≈8,5 ч), 4-й 15Qa (≈13 ч), 5-й 75Qi (≈19 ч). Цены в `Logic` и `Config`.

## Что проверено, а что нет
Проверено без Roblox: серверная логика, цены, сохранение, прохождение миров 2–5 роботом, все окна и анимации. Всё это в собственном имитаторе движка (`game/tests`).
**Не проверено в настоящей Roblox Studio**: физика, скорость на телефонах, настоящие покупки, сохранения и лидерборды на серверах Roblox.

## Папки
- `game/src`: скрипты, `game/assets`: упакованные модели, `game/tests`: проверки и съёмка видео
- `gen`: генераторы моделей (Python), `out/icons`: иконки, `preview`: картинки, `audio`: музыка и звуки
- Сборка: `cd game && rojo build -o ../BrainrotPetSim.rbxl`
