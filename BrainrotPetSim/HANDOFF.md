# Brainrot Pet Simulator: передача проекта

> **Этот файл описывает начало проекта.** Игра уже собрана, текущее состояние и запуск описаны в `README.md`. Цифры баланса, список питомцев и разделы «Состояние» и «Что делать дальше» ниже устарели.

Общайся со мной по-русски. Прочитай этот файл целиком, посмотри картинки в `refs/`, потом продолжай с раздела «Что делать дальше».

## Состояние 26.12: толпа врагов на каждой зоне, новые модели в Studio, НЕ опубликовано
- Опубликована по-прежнему версия 87 (24.12). Всё ниже есть в Studio и в файлах (суммы всех скриптов и миров совпали), но игроки этого ещё не видят.
- Врагов 220 на зону, 880 на мир (было 18-27 на зону): `gen/herd.py`, `NEED`. Запуск по мирам параллельно: `herd.py 1 & herd.py 2 & ...`. Повторный запуск только добавляет места в конец `br`.
- Тело есть только у врагов ближе 340 студов (слабая графика 190), дальние спят: `W.rest`, `bring` в `World`. Ходят все, у кого есть тело, дальние через кадр или два: `Roam.step`, `b.lap`.
- Возврат врагов при 16 игроках до 3 раз быстрее (`crowd`). Имён над врагами до 16 (слабая графика 7).
- Одна охота: не больше 5 ударов (`Hunt.bites`), потом 10-20 секунд покоя. Раньше одна охота убивала стоящего игрока.
- Проверено в Studio: миры 1, 2, 3, 5 с толпой, вокруг игрока ходят 40-70 врагов, 93-114 кадров на Mac в небольшом окне, подгрузка около 4 секунд после телепорта; бой, Auto Farm, смерть и возврат врага через 14 секунд; консоль чистая.
- Переделанные плоские детали (300 врагов и 17 старых моделей) перенесены в Studio, подробно просмотрены в игре в мире 4.
- Не проверено: настоящий телефон, 16 игроков, мир 4 с толпой, каждая из 300 анимаций.

## Состояние 24.12 (ночь): переделаны плоские детали врагов, НЕ опубликовано
- Версия 87 опубликована 24.12 в 17:10 по Киеву (15:10 UTC): 300 новых врагов и всё из раздела ниже.
- После неё переделаны детали у всех 300 врагов и у 17 старых врагов и боссов: капюшоны змей, крылья, плавники, уши, клешни, ласты, перчатки, спины вещей, панцири жуков, домик улитки, плащ. Скрытые внутри треугольники вырезаны, модели стали легче.
- Все 300 и 17 старых просмотрены на рендерах спереди и сзади. Перенесены в Studio 26.12.
- Тестер уже есть в Early testers на сайте (проверено 24.12).
- Порядок сборки: `gen/foes300.py`, потом `gen/unseen.py` (Blender, вырезает невидимое). Старые: `gen/foes_old.py` один раз на файлы после `foes_hd.py`, потом `unseen.py`.

## Состояние 24.12 (вечер): 300 новых врагов, опубликовано (версия 87)
- 300 видов (`gen/foelib.py`, `gen/foes300.py` -> `game/foes`), по 15 на зону; старые враги остались рядом. Модели доделаны до уровня старых.
- Проверено в Studio: во всех 5 мирах у каждого врага есть модель, ошибок в консоли нет; ходьба, атаки, переход на петов и смерть сняты на видео в мире 1 (змея, улитка, скорпион, пчела, обезьяна, акула, кошка, вещи).
- Бой: сильная команда бьёт врага 5-6 секунд (миры 2 и 3), босса мира 5 около 2 минут. Время для слабых команд только посчитано по формуле.
- Прыжок между зонами: раньше сажал на пьедестал, исправлено. После последней правки проверен мир 2, миры 3-5 с предыдущим вариантом (в зоне 4 камера стояла близко). Полоска HP прячется в роликах (`Roam.film`).
- Камера проходит сквозь крону: проверено на сосне, кубическом дереве и дубе мира 1.
- Не проверено: телефон (модели зоны весят около 1 МБ), 16 игроков, выплата арены в игре (по формуле меньше одного врага), каждая из 300 анимаций отдельно.

## Состояние 24.12 (день): новые детали моделей
- Опубликовано 24.12 в 13:37, версия 71 (по журналу Studio): в ней белые слова BIG, LARGE, HUGE (`Sign.tag`) и новый ролик победы над боссом.
- Ещё не опубликовано (24.12, вечер): пустые слоты петов (`Mesh.get`), больше HP врагам и боссам, меньше монет с арен, прыжок между зонами (видео проверено, мир 1), мутировавшие враги, враги активнее ходят и нападают, камера сквозь листву (в Studio есть, все миры глазами не проверены). Идёт: 300 новых противников (`gen/foelib.py`).
- Ещё не опубликовано: платформы зоны 4 стали подъёмом на скалу рядом с лестницей (`gen/climb.py`, все 5 миров; пройден прыжками в мире 1).
- Ещё не опубликовано: водопады снова голубые (сломались в версии 71 от матовой карты), проверены в 5 мирах; дорожки платят чаще и больше скорости (`Config.Mill`), проверены мир 1 уровень 3 и мир 5 уровень 8.
- Опубликовано 24.12 в 13:47, версия 73 (проверено в журнале Studio и на сайте): прошедший туториал входит без подводки камеры (`Tutorial.enter`, параметр `quick`; `World.near`; первое грубое небо 160). Проверено в Studio: обычный вход с бегом сразу, WELCOME BACK, начало метеорита, начало ролика новичка. На телефоне не проверено.
- Все 110 петов и 45 врагов и боссов детализированы из старых моделей (`gen/plates.py`, `gen/foes_hd.py`, в Blender; старые модели в истории git). Перенос в Studio: `gen/rbx.py` делает .rbxmx, потом File -> Import Roblox Model.
- Стады на каждой мелкой части: `Pack.shape`; петы и враги матовые: `Mesh`.
- Мутации: частицы по всему объёму, свет слабее, мелкие детали тоже перекрашены. Проверено в Studio: все 110 петов в мутациях, размеры Big, Large, Huge на трёх петах, команда из шести бегом (60 кадров), все 45 врагов, окно Pets.
- Цифры скорости, гемов и монет: `Kit.number`.
- Проверено дальше: все 110 петов со спины в мутациях, Index, бой с боссом до победы и ролик, цифры в размере телефона.
- Не проверено: слабый телефон, настоящий сервер с 16 игроками.

## Список владельца, 23.12 (вечер): идёт сейчас
Слова владельца. Вычёркивать по мере готовности.
1. Камера не смотрит под пол ни в одном мире: СДЕЛАНО, проверено во всех 5 мирах (по 1200 кадров, 0 ниже пола).
2. Fuse-машина: любые 5 петов, результат на рандом «почти такой же / лучше / сильно лучше», время зависит от редкости, забрать надо самому (Claim), ролик с крутящимися силуэтами (обводка как в метеорите), замедление, выбор, пет улетает в петы.
3. Тестер: игра быстро надоедает, геймплей однотипный. Улучшение дорожек: в каждом мире свой максимальный уровень, каждый уровень визуально уникален, во время улучшения простая, качественная и полностью плавная анимация в стиле игры.
4. Упростить гринд.
5. Намного больше уникальных врагов в тематике зоны и мира, качественные анимации всего, особенно смерти, всё со звуками.
6. Все враги ходят по своей зоне. Иногда сами подходят к игроку и нападают. Если игрок направил петов, враг немного отходит от владельца и переключается на них. Удары врага реально ранят игрока, он может умереть и потерять часть монет.
7. Проверить коллизии абсолютно всего в игре.
8. В магазине нет бустов за гемы, там только донат.
9. В Upgrades всё только за монеты, цены как у уже монетных улучшений: дорого и с каждым новым уровнем дороже.
10. Арена (пен на карте, где бьётся пет игрока) даёт всего 20 монет: награда должна расти с прокачкой игрока.
11. Туториал: пишет, что надо сделать; плавный кинопоказ (мягкие начало, конец, переходы): зоны, прокачка, открытие зон, награды босса, новые миры, ребёрты, Fusion Lab.
12. Враг переключается между игроком и петами плавно, продуманы все случаи.
13. Имя и HP над врагами всегда, в цветах зоны, с бликом как у легендарок (сделано, `client/Plates.luau`).
14. На экране PLAY рядом с игроком нет чужих бреинротов (сделано).
15. Обложка в стиле «Snipe For Animals»: один крупный герой, белые лучи от краёв, синее небо, без текста; заставка: злой зверь, круг-врезка, стрелка, большая цифра. Название игры без эмодзи.
16. Геймпассы и продукты: названия по делу (2X Coins, 2X Luck, Coins Pack 1, Gems Pack 1), без придуманных имён; названия и описания без эмодзи.

### Состояние на 24.12, день (опубликована версия 59, перед ней была 43; номера растут от автосохранений)
- Модели: у 74 петов светящиеся шипы стали рогами, скрытые под лапами и крыльями зигзаги убраны (`gen/spikes.py`), крылья Magma и Electric без рваных полос (`gen/gear.py`).
- Мутации: у 55 петов оттенки одной детали красились по-разному, исправлено в `Mutations.paint`. Все 110 петов просмотрены в Silver спереди и в Magma со спины, Titano во всех мутациях.
- Цифры внизу слева: `Kit.plug` переписан. Туториал пройден в Studio до карточки WELL DONE.
- Коллизии проверены лучами во всех 5 мирах, камера не смотрит сквозь предметы. Награды в монетах ×2. Starter Pack один раз в жизни.
- Анкета сайта: Mild. Kids и Select всё ещё требуют 100 увлечённых игроков 16+ и взнос 1000 Robux или подписку на 2 месяца.
- На сайте написано «Paid Random Items (Policy API Followed)», а PolicyService в игре нет (решение владельца): советую добавить.
- Не проверено: настоящий клиент Roblox, 16 живых людей, новый туториал на телефоне, окно покупки, второй вход для Starter Pack.
- Дальше: владелец установил Blender и просит улучшить ВСЕ модели. Начато 24.12: образец из 3 петов (крупнее голова и лапы, клочья шерсти, вдвое больше граней, запечённые тени) в `gen/hd.py` и `gen/hd2.py`, в игру ещё НЕ вставлен, ждём слово владельца о стиле.
  Запуск на копии папки: `PYLIB=<папка с scipy, scikit-image, pillow для Python 3.13> Blender -b --python hd2.py -- <Имя пета>`, потом `spikes.py`. Файлы выходят меньше прежних: чёрная обводка внутри них игрой не показывалась и убрана.

### Состояние на 24.12, ночь
- Список выше сделан. Опубликована версия 43 (16 игроков вместе, редкие боссы). Все скрипты в Studio равны файлам.
- WELCOME BACK без подлёта камеры, метеорит сразу с космоса (`Tutorial.enter(..., still)`, `Meteor.play()`, `World.bare` прячет границы зон в ролике). Проверено на видео в Studio.
- Сайт: название, описание, 9 пассов и 14 продуктов без эмодзи, цены прежние. Иконка и первая заставка владельца стоят и прошли модерацию.
- Лишние заставки удалены с сайта, остались иконка и «999M».
- Сервер на 16 игроков, правила в `CLAUDE.md`, раздел «Много игроков». Проверено 24.12 в Studio (`StudioTestService:ExecuteMultiplayerTestAsync`, 3 и 4 клиента): свои места на спавне, чужие петы и имена, общая дорожка, общий босс, смерть, выход игрока, час без ошибок. 16 команд рядом (15 поддельных, 147 моделей): 60 кадров на Mac, петы 2,5 мс на кадр.
- Боссы: первый через 10 минут, потом раз в 30.
- 24.12: доступ на сайте переключён с Limited на Public, русское название задано вручную. Как название выглядит на других языках, не проверено. У тестера кнопка Unlock вместо Play: возрастной порог 16+; известная ошибка Roblox с доверенными друзьями: https://devforum.roblox.com/t/4750115
- Kids и Select (дети до 16), проверено на сайте 24.12. Нужны ОБА шага: 100 увлечённых игроков 16+ за 60 дней (сейчас 0, пропуск ожидания 50 000 Robux) И возвратный взнос 1000 Robux либо Plus/Premium 2 месяца подряд. Платит только владелец.
- В анкете Content rating стоит Media Sharing: это ограничивает игру 16+ и закрывает её в 12 странах. В коде игры такого нет (нет CaptureService, загрузки и показа картинок). Анкету исправляет сам владелец.
- Проверки `ArePaidRandomItemsRestricted` в игре нет (решение владельца), а правила Roblox её требуют: яйца покупаются за монеты, монеты за Robux.
- Не проверено: настоящий клиент Roblox, 16 живых людей и телефон при полном сервере, окно покупки, шаги туториала 3-6 вживую и на старых сохранениях, новый вход на телефоне, дорожки 4-го мира и таблички HP в 5-м мире на экране, брови драконов.
- Устарело: `gen/world.py` не знает новых дорожек, `tests/play.luau` ещё жмёт PLAY, в `tests/film/film.luau` старый текст Fuse. Логические тесты здесь не запускались (нет lune).

## Что я хочу
Игра в Roblox: **Brainrot Pet Simulator**, стиль модерн-ретро со stud-текстурами (уровень популярных игр вроде Grow a Garden, Steal a Brainrot).
Нужны: качественные модели, карта, задумка, полный UI (Codes, Settings, Inventory и остальное, как в таких играх), рабочие скрипты и **предпросмотр**, как игра будет выглядеть. Всё презентабельно, на высшем уровне.

## Стиль моделей (главное, утверждён по моим фото в `refs/style_ref_*.jpg`)
- Low-poly с видимыми гранями, но органичный выразительный силуэт
- Stud-текстура поверх самих моделей
- Сочные тёмные цвета, градиент к тёмному снизу
- Злые светящиеся глаза, неоновые акценты, шипы, кристаллы
- Тонкий тёмный контур
- Серьёзные. НЕ мультяшные, НЕ милые, НЕ ультрадетальные (без шерсти, шума, мелких бугров)

Что я уже отверг: модели из простых шаров и кубов; милые с большими глазами и румянцем; фотореализм с шерстью и чешуёй.
Референсы задают только стиль. Персонажи должны быть свои, чужих не копировать.

## Состояние на сейчас
Готово:
- `gen/kit.py`: набор для SDF-скульптинга (плавное объединение форм -> marching cubes -> цвет по вершинам). `CLEAN=True` отключает шум
- `gen/pets3.py`: 12 серьёзных питомцев, гладкая версия. Рендер: `refs/current_smooth_version.jpg`. Берёт предметы из `pets1.py`, `pets2.py`
- `gen/low.py`: перевод в утверждённый стиль (децимация, плоские грани, тайл studs по UV, неоновые глаза, шипы, кристаллы, перекраска). **Код написан и компилируется, но результат ни разу не просмотрен.** Контура в нём пока нет, только заготовка
- `gen/rend.py`: студия и рендер Cycles; `gen/sheet.sh`: общий лист со всеми 12
- `gen/defs.py`: карта (4 острова, мосты, ворота, магазин, машина слияния, лидерборд, дневной сундук, статуя мозга), яйца, сундуки и 3D-иконки для UI, описанные простыми деталями. Карту в сцене я ещё не видел. Питомцы в этом файле старые, не использовать
- `gen/blend.py`: старый экспорт из `defs.py` в GLB, пригодится как пример
- `out/StudTile.png`: своя тайловая stud-текстура

НЕ сделано: скрипты Luau, UI, файл места Roblox, экспорт low-poly GLB, предпросмотр, яйца и сундуки в новом стиле.

Известные недочёты гладкой версии: диско-шар ламы обрезан кадром; у робота оторвана антенна; у коровы один глаз сливается с чёрным пятном; серый фон рендера тусклый.

## Как запускать
Python 3.13 и `pip install bpy numpy scipy scikit-image pillow` (bpy 5.3.1 требует именно 3.13).
Папка `out/` должна существовать, запускать из `gen/`:
- `python low.py s1 Capy Gatt Gela` -> `out/s1.png` (аргументы: имя файла, части имён питомцев)
- `bash sheet.sh` -> `out/sheet.jpg` (в нём используется `timeout`, на Mac его может не быть: убери)
Оси в скульптинге как в Roblox: Y вверх, лицо смотрит в -Z, единица = 1 stud.

## Питомцы и игровой дизайн
Игрок ходит по зонам, питомцы ломают кучи монет, ящики, банки и сундуки, за монеты открываются яйца, питомцы сливаются, зоны открываются, дальше перерождение.

| Зона | Цена зоны | Яйцо | Питомцы (сила; шанс) |
|---|---|---|---|
| 1 Stud Meadow | 0 | 100 | CapybarelloTosterino (5; 70%), GattinoCactusini (9; 25%), PinguinoGelatoni (18; 5%) |
| 2 Pasta Beach | 2.5K | 1.5K | KrabbinoPizzarello (30; 70%), PolpettoBurgerini (60; 25%), AnatraAvocadini (140; 5%) |
| 3 Brain Arcade | 60K | 20K | RobottoLavatrice (250; 70%), DiscolinoLamarini (520; 25%), TelevisioGufetto (1300; 5%) |
| 4 Lava Kitchen | 1.5M | 400K | DraghettoPepperoni (2600; 75%), MuccaUfolini (6500; 24%), ReFormaggioSupremo (40000; 1%, Secret) |

- HP ломаемых по зонам: 10 / 80 / 700 / 7000. Награда: 5 / 50 / 550 / 7000. Множители: куча x1, ящик x3, банка x8, сундук x25
- Старт: бесплатный питомец силой 3, клик 2 урона, 3 слота (до 6)
- Слияние: 5 одинаковых -> Golden (x3), 5 Golden -> Rainbow (x8)
- Перерождение: 10M * 4^n монет, +50% монет
- Улучшения за гемы: Pet Power, Luck, Walk Speed, Equip Slot, Storage
- Бусты за гемы: 2x Coins и 2x Luck на 10 минут
- Коды: RELEASE, BRAINROT, STUDS, PASTA (хранить только на сервере)
- Подарки за время в игре: 1, 3, 5, 10, 15, 25 минут. Дневной сундук раз в 24 часа
- Событие Brainrot Hour: каждые 8 минут на 60 секунд, x2 монет
- Яйца только за внутриигровые монеты, шансы показывать в UI

Это черновой баланс, его никто не тестировал.

## UI
Окна: Inventory (Equip, Equip Best, удаление, слияние), Shop, Index, Codes, Rebirth, Gifts, Teleport, Settings (Music, SFX, Low Graphics, Show Other Pets, Auto Farm). HUD: монеты, гемы, кнопки слева в 2 колонки, баннер события, Auto Farm.
Стиль: цветная шапка со stud-узором, толстая тёмная обводка, шрифт Fredoka One или Luckiest Guy, 3D-иконки через ViewportFrame. Должен работать на телефоне (UIScale).

## Технические решения
- Сборка через Rojo в `.rbxl`, проверка типов `luau-lsp analyze` с определениями Roblox, тесты чистой логики через Lune
- Вся логика и проверки на сервере: дистанция, цена, открыта ли зона, лимит частоты запросов. Клиент только показывает
- DataStore: UpdateAsync, автосохранение, BindToClose; если загрузка не удалась, не перезаписывать данные
- Питомцы двигаются на клиенте, экипировка передаётся атрибутом игрока
- Меши: GLB импортировать через 3D Importer в Studio, имена `<Питомец>_Body`, `_Neon`, `_Glass`. `_Neon` -> Material Neon, `_Glass` -> прозрачность. Контур через Highlight
- Цвет меша в вершинах, сверху тайловая серая stud-текстура. Проверь на одном питомце, что импортёр Roblox сохраняет цвета вершин и повтор UV; если нет, запекай цвет и studs в одну текстуру
- Studs на карте: MaterialVariant на базе Plastic. На DevForum указывали ColorMap `rbxassetid://10509831729` и NormalMap `rbxassetid://10509831753`; я их в Studio не проверял. Запасной вариант: загрузить `StudTile.png`
- ID музыки и геймпассов не выдумывать, оставить пустыми в Config

## Что делать дальше
1. Проверить, доступны ли Blender MCP и Roblox Studio MCP. Если нет, помочь подключить по их официальным README. Без них работать через `bpy`
2. Запустить `low.py` для 3 питомцев, сравнить с `refs/style_ref_*.jpg`, довести стиль. **Показать мне и дождаться «ок», прежде чем делать остальных**
3. Сделать всех 12, затем яйца, сундуки и крупные объекты карты в том же стиле. Экспорт GLB и `.blend`
4. Собрать карту
5. Написать скрипты и UI, собрать `.rbxl`, прогнать проверки
6. Сделать предпросмотр и показать мне скриншоты карты, питомцев и каждого окна UI
7. Дать короткую инструкцию: как открыть, импортировать меши, опубликовать

Честно говори, что проверено, а что нет.

## Обновление: стиль 3 питомцев доработан (ждёт «ок» владельца)
- `gen/low.py`: строгая симметрия, ровные границы цвета (`split`), глаза и неоновые полосы лежат на поверхности (`Slab`, `Veins`), шипы сами садятся в тело (`plant`), скрытые грани удаляются, контур = отдельный вывернутый меш `_Outline` + чёрные швы на стыках. Толщина: `LINE`
- `gen/check.py Capy Gatt Gela`: проверка на висящие шипы, мигание (z-fighting), вывернутые грани
- Пол островов: плоский, studs только в текстуре (решение владельца)
- Остальные 9 питомцев ещё со старыми `extras`, на новом коде не проверялись
- `_Outline` и цвета вершин в Roblox Studio не проверены

## Обновление: блочный стиль карты
- `gen/style.py`: деревья, кусты, камни, горы из блоков (подменяет старые в `props.PROPS`); `world.cliff`: земля с травой, свисающей ступеньками. Пересборка земли без изменения расстановки: `python3 themes.py N ground`, затем `solids.py`
- Клетка на полу и стады рисуются в `Mesh.luau` (`fieldImage`, `studImage`); обводка выключена: `Config.Outline = true` возвращает её везде
- Питомцы из блоков пробовались и отменены владельцем, остались прежние модели и анимации
- Свет: `Fx.Sky` и `Fx.mood` (лучи, облака, размытие вдали), фонари `GLOW` в `World.luau`
- Просмотр: `gen/view/world.js`, `gen/view/anim.js`. В настоящем Roblox Studio не проверено

## Последние правки

- **Противники и боссы**: модели `gen/foes.py`, список `shared/Foes.luau` и `data/Foes.json`, поведение и смерти `Mob.luau`, фильм босса `Boss.luau`, настройки `Config.Boss` (первый через 75 с, потом каждые 7 мин, стоит 5 мин, питомец Secret 12 %, Mythic 2 %).
- **Коллизии**: `gen/solids.py` -> `data/Solids.json`, `Block.luau`; питомцы обходят твёрдые предметы. Цветы и кувшинки остаются проходимыми.
- **Сундуки**: `Chest.luau` + `Vfx.treasure` (мягкие лучи, золотая пыль).
- **Тесты**: `PART=toys|trip|solid|foes|worlds lune run tests/play [мир]`; ролики `lune run tests/film/film <папка> 2 foes|boss`, `... 1 load|extra`, `... <мир+1> look|boss`.
- **Перелёт между мирами** (`Travel.luau`): `power()` = стойка, зарядка и взлёт, `impact()` = приземление, `heal()` = трещины, плиты и камни за 16 с становятся прозрачными и уходят под землю. Те же функции играет `T.watch` у остальных игроков; сервер рассылает `Trip` ("go"/"land") всем в том же мире. Питомцы ждут в стороне (`Body.stay`).
- **Свои VFX**: `gen/vfx.py` рисует листы 4x4 (объёмный дым, пламя, ударная волна, молнии) и одиночные картинки в `assets/Vfx`, `Spark.luau` собирает их на устройстве, `Vfx.luau` = взрыв, зарядка, след, кольца, линии скорости. Обычные `Fx.burst` тоже используют новый дым и искры.
- **Звуки перелёта**: flame, rise, hum, zap, steam, stones, thunder, sonic, pass, tear в `Fx.luau` (официальная библиотека Roblox).
- **Кино-режим интерфейса**: `cinema(true/false)` в `Main.client.luau` плавно уводит HUD за края экрана и возвращает (перелёт, яйца, пушка, приветствие).
- Видео со звуком: `tests/film/film.luau` -> `film.js`, звук `tests/film/real.py` (те же записи, что в игре).
- Вода в мире 1 по колено: под ней настоящее дно (`World.WADE`, деталь `Sand`), плавания и Terrain-воды больше нет.
- Деньги для теста: `Config.StudioCoins / StudioGems` действуют только в Roblox Studio; пока они включены, Studio ничего не пишет в сохранения и таблицы лидеров. 0 = выключить. Проверка: `lune run tests/rich` и `lune run tests/rich live`.
- Колесо: одно бесплатное вращение в час (`WheelWait`), за гемы крутить нельзя.
- `tests/play` ищет рамки вокруг надписей без плашки (обводка должна идти по буквам).

## Состояние на 22.12 (важнее всего, что выше)

- **Загрузка и меню**: `ui/Loading.luau` = сине-фиолетовый градиент со стадами и шкала по центру, без питомцев и монет. Потом размытый фон, логотип (`gen/logo.py`) и одна кнопка Play; подлёт камеры в `Tutorial.luau`, при раннем нажатии ускоряется.
- **Туториал**: купить яйцо, потом победить первого противника.
- **Мутации и размеры** (`shared/Mutations.luau`): перекраска, детали `gen/gear.py` (крылья, нимб, мини-галактика, спутники), частицы, надпись над именем; размеры Big 1.25, Large 1.5, Huge 1.85. Место деталей считает `Mesh.seatOf`, движение `Puppet`; `Puppet.reach` = габарит вместе с деталями.
- **Суставы**: `gen/rig.py`, пределы движения `gen/limits.py`.
- **Питомцы и обзор**: команда идёт по две стороны от игрока, середина свободна; кто встал между камерой и игроком, становится прозрачным (`veil` в `Pets.luau`).
- **Боссы**: пять своих, по одному на мир, атаки в `BossActs.luau`; добычу получает нанёсший больше всего урона.
- **Перелёт** (`Travel.luau`): трещин нет, остались плиты, кубики и камни цвета земли под игроком (`Soil.luau`), след = мазки ветра `Gust*` из `gen/water.py`, посадка точно в центр спавна.
- **Пещеры**: в мирах 2–5 свои цвета (`CAVES` в `gen/themes.py`, меши `Cave2`...`CaveLava5`).
- **Магазин и иконки**: `gen/icons3.py`, `gen/atlas.py`.
- **Проверка деталей мутаций**: `AUDIT=1 MUT=Divine,Galaxy lune run tests/film/film <папка> 2 zoo` печатает, касаются ли детали тела; без `AUDIT` снимает всех питомцев с мутацией. `... team` = команда за спиной игрока, `... caves` = пещеры мира, `... acts` = атаки босса, `... mut`, `... 20_trip`.
- В настоящем Roblox Studio ничего из этого разработчиком не запускалось, только в своём тестовом движке.

## Удержание игрока и меню (23.12, важнее всего, что выше)

- **Меню слева**: одна колонка из 4 кнопок (Pets, Shop, Rewards, Settings), `Hud.Menu`. Остальные окна открываются вкладками слева от окна (`ui/Rail.luau`): Pets = Inventory, Index; Rewards = Daily, Quests, Gifts, Wheel, Goals; табличка зоны сверху = Teleport, Rebirth, Leaderboards. Отдельного окна Codes нет, поле для кода в Settings.
- **Награды** (`ui/Rewards.luau`, правила в `Logic.luau`, выдача в `Core.luau`, числа в `Config.Calendar / Quests / QuestBonus / Goals / GoalGems / Book`): календарь на 7 дней (на седьмой питомец с мутацией), 3 задания в день и бонус за все, цели со ступенями, награда за каждые 10 питомцев в Index, карточка WELCOME BACK с монетами за отсутствие.
- **Правила честности**: пропущенный день ничего не отнимает, выполненные и не забранные задания выдаются сами в полночь (UTC), случайные вещи за Robux не продаются, выдуманных таймеров нет.
- **Обводка только в интерфейсе**: яйца в окнах получают чёрный контур (`Mesh.rim`, ставится в `Kit.drawPet` позади яйца), тёмные плашки тоже (`Kit.block`). Питомцы и всё на карте без контура.
- Картинки яиц для просмотра окон: `node gen/view/peticons.js <папка> Eggs`.
- Проверка: `tests/logic` (месяц возвращений), `tests/play` (все страницы Rewards), ролик `tests/film/film <папка> 1 09_rewards`; `AWAY=<секунды>` со сценой `load` показывает возвращение игрока.

## Возвращение игрока и сцена с метеоритом (23.12)

- **Когда**: `Config.Return`: окно WELCOME BACK только после 10 часов отсутствия (`away`), монеты копятся не дольше 12 часов (`most`), шанс секретки вместо монет 3 % (`secret`). После короткого отсутствия (от 5 минут) монеты просто влетают в баланс, без окна и без секретки.
- **Кто решает**: сервер при входе (`L.comeback`), пока идёт загрузка; секретка сразу в сохранении. Клиент узнаёт из `Hello` (`offline`, `long`, `meteor`) и до PLAY собирает сцену (`Meteor.prepare`).
- **Сцена**: `client/Meteor.luau` (этапы в `Meteor.stage`, около 34 с), космос и планета `client/Planet.luau`. Ошибка в сцене, пропавшее тело или нехватка памяти: камера и свет возвращаются, питомца показывает обычная карточка.
- **Полёт**: один непрерывный путь `way(s)` без склеек: планета висит прямо над настоящей картой (`Planet.place`) и растворяется в дымке, под ней уже остров. Скорость через атмосферу ровная, потом только растёт; белых колец у летящего метеорита нет. Секретка парит и крутится (`float`), ногами не перебирает.
- **Нулевая точка**: модель из `CreateMeshPartAsync` в Roblox стоит по своему нулю (центр шара), а не по середине коробки. Проверено в Studio; `view.js` делает так же.
- **Игрок в сцене**: позы `Body.POSE` + `Body.track` (лежит, садится, трясёт головой, встаёт, удивляется, закрывается рукой, радуется).
- **Камера после любой сцены** возвращается через `Cam.back()`: 0,9 с плавно к обычной камере Roblox. Напрямую `CameraType = Custom` не ставить.
- **Свет**: в настоящем Studio лампы и огонь намного ярче, чем в моём рендере; `lamp.Brightness` после взрыва не выше 1,2.
- **Картинки и модели**: `gen/planet.py` (`python3 planet.py world1_top.png`) -> `assets/Sheet/Earth_*`, `Isle_1`; `gen/meteor.py` -> `assets/Props/Comet1..5(_open)`.
- **Посмотреть в Studio**: `Config.StudioReturn` = "secret" (метеорит при каждом запуске), "coins" (карточка с монетами) или "" (ничего). В опубликованной игре не действует.
- **Проверка**: `PART=back lune run tests/play coins|short|secret|cut|bare|gone|leave`; ролик `AWAY=40000 WORLD=1..5 lune run tests/film/film <папка> 2 meteor`.
- В настоящем Roblox Studio не запускалось.

## Latest changes (effects, water, trip poses)
- Active effects stand in the bottom right corner (`Hud.boosts`): from the bottom up, a full column goes on to the left.
- Names (`ui/Sign.luau`) are drawn on top of the see-through water while a ray finds nothing solid between them and the camera. Pets and the own character never become half transparent (`Cam.luau` step `BPS_Solid`).
- Rivers and seas move by two layers of their own picture (`World.luau`, "Sea"), in all five worlds and at any distance. The flat waves of `Water.luau` are gone, only the waterfalls stay there.
- Trip between worlds: whole poses from `Body.POSE` (gather, load, fly, land, rise) played by `Body.track`, tables CHARGE and LANDING in `Travel.luau`.

## Stands of the spawn, three tables
- `STRONGEST TEAM` is gone (`Config.Boards`, `data/World*.json`). Order of the tables on the map: MOST COINS, MOST REBIRTHS, TOP SUPPORTERS.
- `gen/stands.py` puts the four round stands mirrored beside the paths (the fifth stood on the way to the altar and is gone). Run it after `themes.py` and `plazas.py`. `leaders` in `data/World*.json` says who stands where.
- `client/Stars.luau`: beside the tables the top supporter dances (`Body.DANCE`, a closed ring of poses, 8 seconds), the leaders of coins and rebirths greet (`Body.GREET`), on the last stand turns the secret pet of the world. Name and amount: `Sign.star`; the Robux sign is the Roblox letter U+E002.
- Bodies come from the server (`ReplicatedStorage.Leaders`, `leaders()` in `Main.server.luau`). While nobody leads: a plain body and "NOBODY YET".
- Music: `Config.DanceMusic`, `Config.DanceVolume`; the music of the world gets quieter nearby. The track was chosen by its description, nobody has listened to it.

## State of 23.12 (branch studio-fixes, everything below was seen in the real Studio)
- The place `BrainrotPetSim.rbxl` is the source now: edit in Studio with Play stopped, `save_place`, then `node ../gen/pull.js` (from `game/`) writes its scripts into `src`. `--check` only compares.
- `AlwaysOnTop` billboards are not drawn at all by the engine here: never use them. A night `ClockTime` paints the drawn sky black: keep it by day.
- Stands: dancer, leaders, secret pet and four coloured signs in all five worlds; they are filled before the landing (`World.build(..., ready)`). `Body.sole` keeps both soles on the ground.
- Glow: Neon stays but calmer (`Mesh.soft`). Water, VoidFall and GoldFall are never Neon (`Mesh.sea`), LavaFall is.
- Waterfalls: the living jets need the camera within 520 studs (240 on weak devices).
- Pet cards: `Kit.scene` (home world of the pet, drawn by `Sky.scene`), `Kit.rarity`, `Kit.power`, used in Pets, Index, Egg, Fuse, team bar, hatch card, rewards.
- Meteor: `Lighting.ExposureCompensation` goes down from the blast to the end of the film, `M.reset` puts it back to 0.
- Getting up after the blast: `GETUP` in `Meteor.luau`, poses `hands`, `hands2`, `kneel`, `kneel2`, `bent` in `Body.POSE`.

## Treadmills, speed, water (23.12, seen in the real Studio)
- `client/Treadmill.luau`: look of the treadmill per world (`LOOK`), auto run, bottom panel `Run`, STEP OFF (`LEAVE` poses from `Body.POSE`: sway, squat, spring, tuck, touch, soft, ease; the way back is one path without jumps in speed: `EDGE`, `LAND`, `REST`). The root is anchored only 0.7 s after stepping on: the server must see the player there first, or the reward is refused.
- Speed: `Config.Speed` (points per reward by world, `max` 1500, 10 points = 1 stud/s, nobody walks faster than `top` 200), `L.walk`, `L.run`, state field `speed`, `settings.speed` = switch. The switch is `Hud.speed`, the last slot of the team bar, click only.
- Water: `Mesh.waves()` (net of light) and `Mesh.stream()` (strokes of the current), both 512 px and seamless; moved by `W.move`, which `W.wind` runs every frame. Water is opaque: the engine draws names UNDER see-through surfaces.
- Secret pet sign: `Sign.pet`, as it was before (name, SECRET, bonus).
- Meteor film: `borders(false)` hides zone borders and the `Sand` floor for the whole flight, `borders(true)` brings them back at the blow. Space to island goes through a fire flash (stage "air").
- `Config.StudioReturn` = "secret" now: the film plays at every start in Studio.
- Not checked: phone layout, treadmills of the second zones, leaving a treadmill by walking or jumping, how other players see the run (they get the normal walk), more than 7 pet slots together with the speed slot.

## Melting away (23.12, seen in the real Studio)
- `client/Veil.luau`: every frame after the camera scripts it moves `LocalTransparencyModifier` of players and pets by the state of `Hatch.busy` and `Treadmill.running()`; names, particles, lights and pet signs go with them. Only on the own screen. `Pets.veil` tells `Pets.step` to keep signs and trails off.
- With Auto Hatch nobody comes back between two eggs (`Veil.auto`).
- Not checked: other players (Studio had one player), Auto Hatch with several eggs in a row.

## Treadmill: place and music (23.12)
- The runner stands exactly on one spot (`spot` in `Treadmill.step`; measured: 0 studs in 240 frames).
- The music was silent there because `Fx.near` fades it out within 12 studs of a zone border and the treadmills stand at one. While `Treadmill.running()` it is 1.

## Дорожки: стады на деталях (23.12)
- Сделано: `Treadmill.luau` `skin` (стады на гранях блоков), `Mesh.ball` и `Mesh.hoop` (круглые модели со стадами). Планета 2-го мира заменена блочной ракетой. Проверено на фото во всех 5 мирах, консоль чистая.
- Бег, музыка, исчезновение петов и спрыгивание проверены во всех 5 мирах до замены деталей. Не проверено: другие игроки на экране, телефон, дорожки во вторых зонах.
- ОСТАЛОСЬ (просьба владельца, не начато): при спавне уникального босса мира отправлять игрокам этого мира оформленное сообщение в чат, где он появился и в каком мире.

## Duels, special attacks, bosses, views of the worlds (23.12, seen in the real Studio)
- **Duels:** `server/Duel.luau` decides blow by blow and pushes `Duel`, `DuelStep`, end; `client/Duel.luau` is the film, `client/ui/Duel.luau` the invitation, buttons, prize. `server/DuelPlaces.luau` = flat free places of all worlds. Settings in `Config.Duel`. In Studio `Rivalino` stands at the spawn (`Config.StudioRival`), he never exists in the real game.
- Special attacks wait in a queue (`st.want[side]`): several buttons can be pressed one after another. The cooldown starts with the press on both sides.
- **Special attacks:** `client/PetPower.luau`, only Legendary and Secret, also in boss fights.
- **Bosses:** `client/BossActs.luau`. The breath of the dragon is a stream of studded blocks (`stream`). Boss places without buildings: `gen/spots.js` -> `Foes.json`.
- (history, removed 24.12: now a plain soft light) **Background of the pets:** `client/Views.luau` is generated by `gen/views.js` from real shots in `gen/view/worlds`.
- **Tools:** `gen/push.js file ...` writes files into the closed place, `gen/pull.js --check` compares. A new script must exist in the place first. `gen/duels.js <world> <dir>` for each world, then `gen/duels.js join <dir>`.
- The gifts at the start (10c coins, meteor with a secret pet) are only in Studio (`StudioCoins`, `StudioReturn`). Real players start with 100 coins, 10 gems and no pets.
- **Seen:** win, loss, draw, queue of three attacks, prize without outline, KO on the button, all five bosses, backgrounds of all worlds, clean start without errors.
- **Not checked:** a duel of two real players and the saving of the handed over pet, spectators, touch and gamepad, the loudness of the bosses by ear, the cards "declined".
- **Owner has to decide before release:** the loser loses his best pet; pets can come from purchases, so check the Roblox rules about stakes.

## Громкость, телефон, полоса дорожки (23.12)
Сделано и проверено в Studio:
- Громкость измерена числом (`Volume * PlaybackLoudness`) у боссов пяти миров, в дуэли и для всех вызовов звука в ультах. Падающие камни были в 4 раза громче остального (1430, стало 320), рёв боссов разный (254-534, стало около 340), убавлены колокол и пролёт метеорита. После правки боссы перемерены только в 1-м мире: вместе не громче 346.
- Телефон (Galaxy A06, iPhone 17 Pro, iPhone 7) и iPad в симуляторе: меню и деньги не под джойстиком, окна крупнее, полосы сцен до края, джойстика нет на загрузке и в сценах, плашка дуэли и STEP OFF по размеру пальца, подсказки TAP и HOLD.
- Окно Settings стало выше: строка кода вылезала за край.
- Полоса на панели дорожки обрезана по круглым углам (CanvasGroup), просмотрена во всех пяти мирах.
- Дуэль: пет переходит победителю, копию не выдавать (дюп). Выход из боя: сначала пет переходит, потом пишется сохранение (`Duel.leave` до `Store.save`), проверено чтением кода.

Не проверено: настоящий телефон, звук на слух, дуэль двух живых игроков, геймпад.

## Страница игры, геймпассы, звук по записи (23.12)
- `store/`: 3 заставки, иконка игры, 9 иконок геймпассов, все тексты в `store/STORE.md`. Собирает `sh store/build.sh [small]` (headless Edge). Геймпассы на сайте не созданы, `id = 0`.
- Имена на странице длиннее («Coin Rain (2x Coins)»), в самой игре остались короткие: длинные не проверены в карточках магазина.
- Звук проверен по записи из Studio (видео Studio пишет и звук; при тихом тесте громкость 1%, запись усиливается в 100 раз): босс 1-го мира и дуэль с Rivalino без перегруза. Удар метеорита перегружался, взрыв и гул перед ним убавлены в `Meteor.luau`.

### Пакет для ChatGPT (23.12)
`store/chatgpt/`: в ChatGPT владельца влезают только 2 картинки, поэтому два листа `A_pets_logo.png` и `B_eggs_bosses.png` (рисует `store/src/sheets.html`, исходники рядом) и один общий промпт в `PROMPTS.md`. Готовые картинки владельца потом привести к 1920×1080 и 512×512. В ChatGPT промпты не проверены.

### Обложки с королями и 2D-значки (23.12)
Новые кадры `store/src/shots` (короли на чёрном и зелёном фоне вырезаются в `art.html`, функция `king`). Плоские 2D-значки геймпассов отменены владельцем, в `store/passes` снова первые. В самой игре значки не менялись. На сайт ничего не загружено.
- **Sharp covers (23.12):** main and duel shots are stitched from 6 zoomed captures each (2620x1584, `store/src/stitch.html`); kings on the worlds cover come from FOV 42 shots `kings1..3`. The world backgrounds there are still `gen/view/worlds` (1018 px high, shown at 1130).

## Release (23.12, in progress)
- Texts, emojis and prices: `store/STORE.md`. The place was never published (PlaceId 0), nothing exists on the website yet.
- The first publish has to be done in the Studio window (File > Publish to Roblox); passes then through `open_cloud_invoke` (`POST /game-passes/v1/universes/<id>/game-passes`, scope game-pass:write), ids into `Config.Passes`.
- **Blocks the public release, Roblox rules:** (1) a duel takes a pet from the loser and has random parts = wagering of items of value, not allowed; also a transfer of paid items (`IsPaidItemTradingAllowed`). Owner decides what the winner gets instead. (2) Eggs cost coins and the Starter Pack sells coins = paid random items: exact odds before buying (now rounded to 0-2 digits, chances of mutations and sizes are not shown), `PolicyService` `ArePaidRandomItemsRestricted` is not used anywhere yet.
- Products (coins, gems, boosts) still have id 0: their buttons do nothing.
- Audience: under 16 only after ID or face check, 2FA, a fee or Plus/Premium, and 100 plays of engaged 16+ players. Until then only age-checked 16+.

## Release, 23.12 evening
- Duels removed from the game, the place and the store texts (the sections above about duels are history).
- Egg window: exact odds with the player's luck, button "Odds Details" = mutations and sizes. Seen in Studio.
- Checked in Studio with `StudioCoins = 0`, `StudioGems = 0`, `StudioReturn = ""` (= a new player of the real game): 100 coins, 10 gems, no pets, no meteor, tutorial starts. Values are back.
- Still to do: publish the place, pictures, passes and products (put their ids into Config), check the purchase window, open for everybody.

### Store and starter pack popup (23.12, later)
- Created on the website with pictures, emojis and prices: 9 passes and 14 products, ids in `Config`. `store/products/*.png` come from `store/build.sh`.
- Starter pack popup: seen in Studio (entry, price button, exit in 0.6 s, no errors, comes out at its time). Not seen on a phone yet.
- The purchase window does not open in the local file (no universe). Check it in the published place. The owner of the experience owns every pass, so test with products or another account.
- To do: File > Publish to Roblox As over the start place, content questionnaire, audience, screenshot of the page.
- Audience rules (Roblox docs, 18.12): 16+ needs an age check and the first question of the questionnaire; all ages needs 2FA, Plus/Premium for 2 months or a refundable 1,000 Robux fee, the whole questionnaire and an evaluation. Friends under 16: File > Invite early testers (up to 10) or trusted friends.

## Published, 23.12 night (place versions 10 and 11)
- The live game is the CLOUD place opened in Studio; edit there and in `game/src`, then File > Publish and look at the version history. Running servers keep the old version until everybody leaves.
- v10: ink under the holes of digits (`Kit.plug`), Fast Hatch no longer free for the creator, shake and two pet attacks by clock, light 0.82 and no specular, egg window not rebuilt before the film, name tags on `rig:heart()`.
- v11: ground corners closed. `world.cliff` moves each wall outwards along its own normal, so outer corners stayed open (1182 walls + 607 lips per world, up to 1.1 studs). `gen/seams.js` adds the pieces to `game/assets/Ground` (run it after `themes.py`). Independent check: open wall ends 3547 -> 0 in every world. Seen in Studio: corners in all 5 worlds.
- v11: walking speed = 26 + 150 * (points / 1500) ^ 0.6 (was points / 10). Seen on a treadmill: 26, 28.8, 30.3, 31.5, 32.5. The maximum is still 176.
- The ground inside the local `BrainrotPetSim.rbxl` is still the old one (`push.js` writes only scripts). The cloud place and the files are right.
- White Roblox top bar in the live game: no setting for developers found, our code does not touch it. In Studio it is dark. Cause unknown.
- Not checked: the published version on a real client, the purchase window, the starter pack popup on a phone.
