# CowHorror — Chapter 2 "FARM": `env_farm.glb` + `env_farm_gore.glb` + `env_farm_dreams.glb` + `veh_pickup_farm.glb` (v14: забор из разных материалов, небо и начала снов; v13: лаз в заборе, переход дом–коровник, генерируемые сны; v12: пикап, таран ворот, поимка, сны; v11: въезд из кукурузы с огнями; v10: подземные ходы; v9: дом шире, ангар)

- `assets/farm/models/env_farm.glb` — the location: structures, furniture, gameplay objects and markers.
- `assets/farm/models/env_farm_gore.glb` — **a separate gore layer**: blood, meat chunks, bones, cow skulls, carcasses on hooks, the dead dog and calf. Add it as a child of the farm scene when you need it. Skip it for playtests so the map stays light. It uses the same coordinates as the main file, so it sits on top of it without any offset.
- Demo scene: `godot/demo_farm.tscn`. It loads both files and starts the camera at the spawn in the corn. Hang the scene root on `cowhorror_setup.gd`.
- **No text anywhere on the map**: no newspapers, no wall writing, no tally marks. The monster is now called **It**, and the marker names follow that (`it_*`).

Axes: Blender (X, Y, Z) maps to Godot (X, Z, −Y), so north is −Z in Godot. All coordinates below are in Blender metres.

## v15 (2026-12-22): выезд в грозу, запасные фонарики

- **Выезд** (узлы `Storm` и `FarmExit`, колея за восточными воротами): `trigger_farm_exit` → `marker_exit_stall` (29 м за воротами, пикап глохнет) → `marker_farmer_caught` (фермер, 9,5 м за воротами), `marker_cow_farmer_attack` — откуда из кукурузы вылетает корова → `path_exit_after`, `path_exit_01…03` → `marker_exit_end`. `trigger_chapter_end` переехал туда же. `event_farmer_blood` появляется, когда фермера съели.
- **Фонарики** `pickup_item_flashlight_01…07`: чулан, погреб, кухонный стол, коровник, ангар, бойня, гараж. Спрятаны, показываются по одному через `FlashlightSpares`.
- **Исправлено:** запасные точки ключа (`part_spawn_key_02`) и ремня (`part_spawn_fanbelt_02`) висели в воздухе. Теперь на кухонном столе и на полке чулана.
- В снах число «друзей» зависит от компании, см. README.

## v14 (2026-12-22): новый забор, небо и начала снов

**Забор** (`scripts/farm_fence.py`) — вместо сплошных досок разные материалы по кругу:

| Сторона | Что стоит (метры вдоль стороны) |
|---|---|
| Юг | 0–56 красный кирпич со столбами · **56–96 кованая ограда** (место прибытия) · 96–140 профлист |
| Восток | 0–34 профлист · 34–60 бетонные плиты ПО-2 · 60–80 кирпич и ворота · 80–110 плиты |
| Север | 0–46 доски · 46–97 рабица с колючкой и листами · 97–140 плиты |
| Запад | 0–38 кирпич · 38–78 доски · 78–110 рабица |

- **Лаз** там же (x 75,4–76,6, высота 1,1 м, только пригнувшись): прутья выломаны и разогнуты, цоколь выбит, рядом лежит вырванная секция. Метки `marker_fence_crawl_out / _in` не изменились.
- Объекты: `env_farm_fence_brick-col`, `env_farm_fence_slabs-col`, `env_farm_fence_metal-col`, без своей коллизии — `env_farm_fence_wood`, `env_farm_fence_iron`, `env_farm_fence_mesh`; их держит `env_farm_fence-colonly`. Старого `env_farm_fence-col` больше нет.
- Новые текстуры 128 px: `tex_fence_brick_red`, `tex_fence_po2`, `tex_fence_iron_old`.
- ~236 тыс. треугольников на ферму.

**Проверено в Godot 4.7.2:** капсулой пройден весь периметр через каждые 0,25 м (пригнувшись и в прыжке) — проход один, лаз. Прежние маршруты, таран ворот и подземка — как были.

**Сны** — код, см. README, раздел v14.

## v13 (2026-12-22): лаз в заборе, переход дом–коровник, генерируемые сны

**Забор.** Сплошной со всех сторон. Завалившиеся пролёты больше не сквозные: верх выломан, низ (1,6 м) стоит. Вход на ферму — только **низкий лаз** в южном заборе (x 75,4–76,6, высота 1,1 м — как подземные лазы): пролезть можно, только пригнувшись. Метки `marker_fence_crawl_out` (снаружи) и `marker_fence_crawl_in` (внутри). Велики бросают снаружи (`trigger_bikes_drop`, `marker_bike_drop_*` — как было).

**Переход дом ↔ коровник** — `farm_house_cowshed_passage-col`: крытая пристройка над проулком между домом и коровником (x 44,2–46,9, y 33,05–37,9). Дверь из мастерской дома (запад дома, y 36,3–37,6, пол дома 0,6 м — к порогу пандус) и дверь в стойло коровника (y 33,35–34,65, кормушка в этом месте разомкнута, можно пройти в центральный проход). Торцы пристройки выломаны с обеих сторон, поэтому проулок остаётся сквозным. Метка `marker_passage_house_cowshed`.

**Сны.** `env_farm_dreams.glb` теперь содержит только 4 куба с небом-шумом, `dream_N_player_spawn` (центр куба, земля на −20 м) и скрытый набор материалов `dream_kit_materials`. Старые статичные сцены и метки снов (`npc_*`, `realize`, `spawn_shadow_*`, `edge_*` и т. п.) удалены: весь сон генерирует `godot/dream_world.gd` — бесконечный мир вокруг игрока кусками 16×16 м, закольцованный внутри куба. Темы: bridge (бесконечно под мостом), house (бесконечная квартира), field (кукурузный лабиринт), tree (поля с одинокими деревьями). Подробно — README, раздел v13.

**Проверено в Godot 4.7.2:**
- лаз: пригнувшись (капсула 0,95 м) проходит, стоя (1,7 м) — нет;
- из коровника через пристройку в дом и вдоль проулка насквозь — проходит;
- все прежние маршруты, включая подземку после `reveal_underground()`, — проходят;
- сны: 4 разных куба, мир строится вокруг игрока, закольцовка работает (60 м пешком — 2 сдвига, игрок на полу), смерть во сне только когда будят, при «никого свободного» все 4 сна сами дошли до смерти.

## v12 (2026-12-20): пикап, таран ворот, клетки, спрятанная подземка, сны

### Пикап — `assets/farm/models/veh_pickup_farm.glb` (+ `.blend`)
Отдельный файл, 1 816 треугольников, текстуры 128 px. В демо-сцене стоит на `marker_pickup` (94.4, 70, 0) носом на восток, в гаражные ворота. Перёд — +X, водитель — слева (+Y в Blender).
- **Узлы:** `pickup_body`, `pickup_interior` (сиденье, приборка со стрелками, коврики, обивка дверей), `pickup_glass`, `pickup_door_L/R` (петли спереди — крутить вокруг Y), `pickup_hood` (петля у стекла), `pickup_tailgate` (откидывается назад), `pickup_steering_wheel`, колёса `wheel_FL / FR_flat / RL / RR` (переднее правое спущено — его меняют).
- **Коллизия:** `pickup_hull-colonly` — коробка кузова, её удобно взять как форму для `VehicleBody3D`.
- **Метки:**
  - места: `seat_driver`, `seat_passenger_1`, `seat_passenger_2`, `seat_bed_1`; камера водителя — `cam_driver_eye`;
  - куда ставить запчасти: `part_slot_key` (замок зажигания справа от руля), `part_slot_battery`, `part_slot_fanbelt`, `part_slot_wheel_FR`, `part_slot_jack`, `part_slot_fuel` (горловина бака);
  - ручки и прочее: `door_handle_L/R_out`, `door_handle_L/R_in`, `hood_latch`, `tailgate_latch`, `horn`, `exhaust`.
- **Запчасти — отдельные `.glb`:** `prop_pickup_key` (ключ на кольце с коровьим колокольчиком), `prop_part_battery`, `prop_part_wheel`, `prop_part_fanbelt`, `prop_part_jack`, `prop_part_fuel_can`.

### Где лежат запчасти (`env_farm.glb`)
Метки `part_spawn_<fuel_can|battery|wheel|jack|fanbelt|key>_01/02`. **_01 — место из сценария**, _02 — запасное для перепрохождений. Сами предметы (`prop_part_*`, `prop_pickup_key`) ставит игра, в карте их больше нет. Старые `item_battery`, `item_spare_wheel*`, `item_jack`, `item_fanbelt`, `item_keyring` и запечённые `prop_jack` / `prop_fanbelt` убраны — их места стали `_01`.
- канистра — гараж (обе точки), с неё начинается охота;
- аккумулятор — погреб дома, на зарядке / верстак в ангаре;
- колесо — сеновал / ангар у грузовика;
- домкрат — верстак в бойне / проход коровника;
- ремень — верстак в дальнем конце коровника / чулан в доме;
- связка ключей (зажигание + замок ворот фермы) — гвоздь у двери спальни на 2 этаже (`farm_house_key_nail`) / кухонный стол;
- после поимки связка у фермера на поясе, запасное место — нора-логово: `marker_key_den_alt`.

### Ворота гаража — таран
Старые `door_obj` ворот гаража заменены на две створки из гофры: `gate_leaf_L_s0-col` и `gate_leaf_R_s0-col` (петли на x 99, y 67.5 / 72.5). У каждой две дочерние стадии вмятин — `gate_leaf_<L|R>_s1` и `_s2` (у s2 оторван угол). Снаружи — цепь с амбарным замком `farm_garage_gate_chain`, рядом порванная `farm_garage_gate_chain_broken`. Метки `marker_gate_ram_center`, `marker_gate_padlock`.
Люди заходят в гараж через **заднюю дверь** в западной стене: `farm_garage_back_door-col` (приоткрыта), снаружи `marker_garage_back_door`.
Всё это сам подключает `cowhorror_setup.gd` — узел **GateRam** (`godot/gate_ram.gd`), подробности в README.

### Подвал бойни — 4 клетки
У дальней (северной) стены подвала четыре клетки по 1.6 м: `farm_basement_cages` + коллизия `farm_basement_cages-colonly`, дверцы `cage_door_01..04-col` (петля слева). Засов только снаружи: `cage_latch_NN` — где стоит спасатель, `cage_drop_NN` — куда фермер бросает тело. Столы перенесены к южной стене. Старые `marker_basement_captive_*` остаются.

### Подземка спрятана до поимки
Все входы в подземные ходы закрыты:
- `ug_cover_cellar` (доски на погребе), `ug_cover_garage_pit`, `ug_cover_hangar_pit`, `ug_cover_cowshed_hole`, `ug_cover_haybarn_hatch` + `ug_cover_haybarn_hay` (сено на люке), `ug_cover_field_sw`, `ug_cover_field_e` — все с коллизией;
- будка убежища заперта (`lock_shelter_hut`), дверь закрыта;
- свежие раскопы `ug_dug_*` (кучи земли у открытых входов) скрыты при старте.
После сюжетной поимки игра вызывает `reveal_underground()` — крышки и замок исчезают, раскопы появляются, дверь будки открывается.

### Сны — `assets/farm/models/env_farm_dreams.glb`
119 объектов, ~11 тыс. треугольников. Четыре закрытых куба 120×120×85 м далеко под фермой (z ≈ −700, по x −380 / −80 / 220 / 520), друг друга не видят:
1. `dream_cube_1_bridge` — под мостом, бетон сверху, неба не видно;
2. `dream_cube_2_house` — чужой дом, NPC уходят за угол, коридор зациклен (`loop_from` → `loop_to`);
3. `dream_cube_3_field` — поле под чёрным небом;
4. `dream_cube_4_tree` — поле с одиноким деревом на холме и камерой Армана на штативе (`marker_arman_camera`).
В каждом: `dream_N_sky_shell` (небо-шум, материал `mat_dream_sky`), `dream_N_scene-col`, `dream_N_scene_props`, `dream_N_kill_fall` (куб под обрывом) и метки `dream_N_player_spawn`, `npc_spawn_01..03`, `npc_path_*`, `npc_vanish_*`, `realize`, `sky_reveal`, `spawn_shadow_*`, `spawn_farmer`, `spawn_cow`, `spawn_void_01`, `edge_*`. Свет — `light_d_dream_N_*`. Всё в слое отрисовки 20, чтобы луна фермы туда не светила. Кубы разнесены минимум на ~280 м и закрыты со всех сторон — спящие друг друга не видят и не слышат.
Падение с острова в пустоту (`kill_fall`), пока игрока не будят (`lethality < fall_lethal`, ≈ давление 0.5), не убивает: сон выбрасывает обратно на `player_spawn`, сигнал `npc_cue("fell_back")`. Когда будят — падение = смерть = пробуждение.

**Проверено в Godot 4.7.2:**
- `env_farm.glb`: 29 источников света, 89 меток, у всех пол под ними.
- После `reveal_underground()` все маршруты капсулой проходят, как в v11.
- Таран: три удара → s1, s2, цепь рвётся, створки распахиваются на 80°.
- Сны: 4 куба нашлись, игрок спавнится и стоит на полу, смерть во сне → пробуждение, при поимке всех — общий провал с временем последней смерти.

## v11 (2026-12-20): въезд из кукурузы, огни-ориентиры

**Начало главы — в той же кукурузе, что в конце степи.** К югу от фермы появилась полоса кукурузы X 40..112, Y −100..−40, она сливается с кукурузным кольцом. Текстура и высота те же, что в `env_steppe_loc03`: `tex_l3_corn_row`, 2.6 м, объёмные ряды с поперечными карточками. Кукуруза вокруг всей фермы теперь тоже на этой текстуре.
- **`spawn_farm`** перенесён в кукурузу на (78, −92), примерно в 90 м от забора, лицом на север. Рядом `marker_arrive_bike_01..04` — игроки ещё на великах.
- **Тропка.** К дыре в заборе ведёт притоптанная тропка (`path_arrive_01..09`). Сначала она немного виляет, с y −55 идёт прямо на дыру. Маршрут коровы сзади — `path_cow_arrive_01..05`.
- **У забора:**
  - `trigger_bikes_drop` (бросить велики), `marker_bike_drop_01..04`;
  - `marker_fence_climb_01/02` (перелезть через забор);
  - `trigger_cow_stop_fence` (корова дальше не идёт), `marker_cow_retreat`.
- **Огни-ориентиры:**
  - три керосиновых фонаря на кольях 3 м вдоль тропки, на уровне верхушек кукурузы;
  - четыре фонаря на столбах южного забора;
  - фонарь на столбе 11 м над дырой, его видно поверх кукурузы издалека.
  - Свет — новый тип `light_l_*` (оранжевый, мерцает как огонь, гаснет только дальше 140 м) и `light_p_farm_beacon`.
- **Ореолы у огней.** У каждого огня есть ореол-билборд `mat_halo_*`: он светится сам, туман его не гасит. У кольев и у высокого фонаря есть ещё ореол `*_halo_far`, он рисуется поверх кукурузы — так огни «просвечивают» сквозь стебли. Его видно только пока игрок в поле (куб `zone_halo_far_arrival`). Во дворе и в доме он выключен, иначе светил бы сквозь стены.

**Играбельная зона снова вокруг фермы:** кукурузное кольцо плюс полоса въезда. Огромное поле из v10 осталось только декорацией за невидимыми стенами: с крыши ангара или со второго этажа видно поля и лесополосы, края мира нет. Метки поля из v10 убраны: `it_field_spawn_*`, `zone_field_near`, `marker_field_*`.

**Проверено в Godot 4.7.2:**
- 29 источников света, 91 метка, у всех пол под ними.
- Капсулой прошёл от `spawn_farm` по тропке через дыру во двор, остальные 23 маршрута тоже проходят.
- Сделал настоящие кадры из движка ночью, с туманом: огни видны и со спавна, и с середины тропки, а изнутри дома ореол сквозь стены не светит.

## v10 (2026-12-19): огромное поле, подземные ходы, новые стены и печь

**Поле вокруг фермы.** Играбельная зона теперь около 640 × 580 м: X −240..400, Y −235..345. Невидимые стены `env_farm_bounds-colonly` стоят по её краю, в тумане. Колея к трассе уходит через северную границу, там в стене разрыв.
- **Рельеф:** земля тянется примерно на 2 км в каждую сторону. Поле пологое, волны до ±1.8 м. Дальше 650 м от фермы земля поднимается к горизонту на 30–40 м. С туманом в `demo_farm.tscn` (плотность 0.02) края не видно.
- **Что растёт и стоит:**
  - вокруг фермы, как раньше, кукурузное кольцо;
  - за ним четыре лесополосы (север, восток, юг, запад) с просеками;
  - на северо-западе подсолнух, 2 м, в рядах есть тропинки;
  - на юге нескошенная пшеница, около 1 м;
  - на востоке пахота;
  - остальное стерня: копны, длинные скирды и рулоны, за ними можно прятаться (`env_field_haystacks-col`).
- **Ориентиры:**
  - ЛЭП на деревянных опорах через северное поле;
  - ржавая водонапорная башня на северо-востоке;
  - полевой вагончик на юго-западе;
  - брошенная телега у подсолнуха.
  - Метки: `marker_field_water_tower`, `marker_field_wagon`, `marker_field_cart`.
- **Горизонт:** по кругу на 800–1150 м стоят силуэты деревьев (`env_field_horizon_trees`). Если туман выключить, края земли всё равно не видно.
- **Куски поля:** подсолнух и пшеница нарезаны кусками 64 × 64 м, объекты `env_field_chunk_*`. `cowhorror_setup.gd` ставит им дальность прорисовки `field_view_distance` (230 м) с плавным исчезновением.
- **It в поле:**
  - точки появления `it_field_spawn_01..14` — кольцо в 190–260 м от фермы;
  - `zone_field_near` — куб вокруг фермы. Если игрок вышел из него, он «слишком далеко», и It начинает охоту (см. сценарий).

**Подземные ходы.** Уровень пола −3.0 м, как у подвала бойни.
- **Высоты:**
  - лазы 1.1 × 1.1 м — только присев (Ctrl), капсула игрока не выше 1.0 м;
  - наклонные лазы 1.25–1.35 м;
  - проходы в рост 2.3 м;
  - стоя в лаз не пройти — это проверено.
- **Помещения:**
  - **бомбоубежище** под двором (X 75..87, Y 61..70.5): нары, стол с огарками, вентиляция с ручкой, баки, горка противогазов, гермодверь, кровь;
  - **логово фермера**, земляная нора с крепью (X 24..31, Y 55..62): тюфяк, банки, гроздь коровьих колокольчиков, череп коровы на столбике в кругу огарков, куча одежды;
  - **кирпичный коллектор** (X 112..118, Y 60..68): трубы, вентили, скобы к закрытому люку.
- **9 входов** (метки `marker_ug_*`):
  1. погреб дома — лаз в восточной стене;
  2. бетонная будка убежища во дворе (X 77..79, Y 72..78), лестница вниз;
  3. смотровая яма под пикапом в гараже;
  4. вентиляция подвала бойни. Решётка теперь отдельный объект `farm_basement_vent_grate-col`, её можно сорвать в коде; проём увеличен до 1.1 м;
  5. яма в полу ангара;
  6. провал в полу коровника, в проходе между кормушками;
  7. люк в сеновале;
  8. выход в кукурузу за западным забором (бетонный оголовок, сорванная решётка);
  9. выход за восточным забором.
- **Кольца под землёй:**
  - дом → логово → сеновал/коровник → дом;
  - дом → убежище → гараж → коллектор → ангар.
  - Плюс выходы наверх в разных концах фермы.
- **Укрытия:** `hide_ug_shelter_bunk`, `hide_ug_den_clothes`, `hide_ug_collector_pipes`, `hide_ug_garage_pit` и три тупиковые ниши `hide_ug_niche_*`.
- **Для кода:**
  - `zone_crawl_NN_*` — кубы по всем лазам (23 шт.). Внутри игрок принудительно присевший, а фермер переключается на анимацию «ползком»;
  - `farmer_ug_patrol_01..20` — маршрут фермера под землёй.
- **Свет:** `light_d_shelter_flicker`, `light_d_den_lantern_flicker`, `light_d_collector_dim`. Остальное — темнота и фонарик.
- **Текстуры** 128 px: `tex_ug_earth`, `tex_ug_brick_wet`, `tex_ug_shelter_wall`, `tex_ug_mudfloor`.

**Дом: перерисовал текстуры и печь.**
- Перерисованы `tex_fh_wall_int`, `tex_fh_wallpaper`, `tex_fh_plaster_ext`, `tex_fh_ceiling`. Пятен-«камуфляжа» больше нет: ровная побелка и краска, редкие чёткие дефекты — сколы, трещины, протечки, отклеенные обои, обвал штукатурки до красного кирпича. Добавились плинтус и бордюр обоев под потолком. Раскладка по высоте прежняя, UV не менялись.
- **Русская печь** в летней кухне собрана заново:
  - цоколь, подпечек с дровами, шесток в нише со щёками;
  - арочное устье с копотью, чугунок и заслонка;
  - печурки, карниз лежанки с тюфяком;
  - перекрыша, труба с задвижкой, занавеска.
  - Новые текстуры: `tex_fh_stove` (побелка по кирпичу) и `tex_fh_soot` (копоть, альфа).
- Старая плита на кухне тоже в новой побелке.

**Проверено в Godot 4.7.2:**
- Импорт без ошибок.
- 21 источник света и 67 меток, под каждой есть пол.
- Прогнал капсулу по 24 маршрутам, 23 проходят. Из них 12 подземных, капсулой 0.95 м: все входы, все помещения, оба выхода в поле туда и обратно. 24-й маршрут — стоячая капсула 1.7 м: в лаз она не проходит, так и задумано.
- Около 209k треугольников.

## v9 (2026-12-19): дом шире + большой ангар

**Дом фермера** теперь 25 × 26 м вместо 20 × 16 (X 47..72, Y 32..58). Старые комнаты остались на месте, вокруг них два новых крыла — западное и северное, на обоих этажах. По старому контуру дома стоят перегородки с проёмами. Получились кольца для погони:

- **1 этаж:**
  - малое кольцо: холл ↔ мастерская ↔ западные сени ↔ коридор;
  - большое кольцо: коридор → западная кладовая → СЗ сени → летняя кухня (бегать вокруг русской печи) → мастерская-коптильня → чулан → прихожая → коридор.
- **2 этаж:** площадка → чулан наверху → коридор → комната деда → СЗ площадка → сушилка → трофейная → спальня фермера → коридор → площадка. В сушилке простыни и шкуры на верёвках закрывают обзор.
- **Между этажами:**
  - главная лестница;
  - **задняя лестница** в СЗ углу;
  - гнилой **пролом в полу** трофейной: прыжок вниз в коптильню, около 3 м;
  - пролом из разрушенной детской в кладовку;
  - погреб.
- **Выходы наружу:**
  - парадная дверь на восток;
  - **новая дверь на север** (из коптильни);
  - **новая дверь на запад** (из СЗ сеней, у задней лестницы);
  - три пролома: запад (теперь ведёт из западной кладовой), юг, восток.
  - Задняя дверь по-прежнему заколочена.
- **Новые укрытия:** `hide_nw_wardrobe`, `hide_under_back_stair` (низкий лаз), `hide_summer_kitchen_table`, `hide_grandpa_wardrobe`, `hide_drying_sheets`. Метку `hide_closet` сдвинул внутрь чулана: в его северной стене теперь проём.
- **Маршрут фермера по дому:** `farmer_house_patrol_f1_01..09` и `farmer_house_patrol_f2_01..10` — по одному кольцу на этаж.
- **Метки:**
  - `marker_house_north_door`, `marker_house_west_door`;
  - `marker_back_stair_bottom` / `_top`;
  - `marker_floor_hole_north`;
  - `marker_farmer_spawn` переехал на (44.5, 40), за новое западное крыло.
- **Свет:** `light_d_house_north_flicker` (летняя кухня), `light_d_house_trophy`.
- **Что переехало из-под новых крыльев:**
  - старое дерево — на (41.5, 63);
  - колода с топором — на (43.5, 54.4);
  - кровавый след и кости разложены вокруг дома;
  - поленница из будущего ангара — на (88, 30).
- **Крыша:** та же, уклон прежний, поэтому конёк стал выше.

**Ангар** стоит в пустом юго-восточном углу: X 100..134, Y 6..30 (34 × 24 м). Арочный, высота 11 м, из ржавого профлиста. Его видно сразу от дыры в заборе.

- **Входы:**
  - ворота на запад шириной 12 м: одна створка отъехала, вторая сорвалась с ролика и висит наискось;
  - дверь и пролом на востоке;
  - три выпавших листа в боковых стенах (`marker_hangar_wall_gap_*`).
- **Внутри:**
  - **мостки** на высоте 4 м по северной стороне, с двумя лестницами — кольцо: вверх по одной, вниз по другой;
  - посреди мостков провал, через него лежит доска шириной 35 см;
  - **лабиринт из тюков сена**: стенки до 2.5 м, коридоры около 1.5 м;
  - грузовик на чурбаках (под ним лаз высотой около 1 м);
  - трактор без передних колёс, сеялка, цистерна, бочки, покрышки, верстак;
  - таль с тушей (туша и кровь — в gore-слое).
- **Крыша дырявая:**
  - часть листов выпала, через дыры светит луна;
  - часть проржавела насквозь (альфа-текстура);
  - у восточного торца обвал.
- **Укрытия:**
  - `hide_hangar_under_truck` — игроку нужно присесть до высоты около 0.95 м;
  - `hide_hangar_bales`, `hide_hangar_tank`, `hide_hangar_tyres`, `hide_hangar_catwalk_end`.
- **Метки:**
  - `marker_hangar_gate_west`, `marker_hangar_door_east`, `marker_hangar_hole_east`;
  - `marker_hangar_stair_1/2_bottom/top`, `marker_hangar_catwalk_gap`;
  - `farmer_hangar_patrol_01..07`;
  - общий патруль фермера (`farmer_patrol_*`) теперь тоже заходит в ангар.
- **Свет:** `light_d_hangar_flicker` (лампа под аркой), `light_d_hangar_bench` (у верстака).
- **Текстуры** новые, 128 px:
  - `tex_hangar_corrugated`, `tex_hangar_corrugated_holes` (альфа);
  - `tex_hangar_floor`, `tex_hangar_grating` (альфа);
  - `tex_hangar_bale`, `tex_hangar_machinery` (атлас 2×2).
  - Текста на ферме по-прежнему нет нигде, на ангаре тоже нет вывесок.
- **Коллизия:**
  - всё крупное — `-col`;
  - лестницы мостков — пандусы `farm_hangar_stairs_ramp-colonly`;
  - задняя лестница дома и ступени у новых дверей — `farm_house_ext_ramps-colonly`.

**Проверено в Godot 4.7.2:**

- Импорт без ошибок.
- 18 источников света и 55 меток, под каждой меткой есть пол. Все укрытия тоже стоят на полу.
- Прогнал капсулу игрока (r 0.28, h 1.7) по 11 маршрутам, везде проходит:
  - дом: оба кольца 1 этажа, кольцо 2 этажа, обе лестницы, выходы на север и на запад, западный пролом;
  - ангар: по земле через лабиринт и восточную дверь, через щели в стенах, по мосткам с доской через провал;
  - под грузовиком — капсулой высотой 0.95 м.
- В основном файле около 140k треугольников.

## Layout (my own, not the sketch)

The yard is 140 × 110 m, surrounded by corn taller than a person, all the way to the edge of the map. Nothing else is around: no trees, no tree belts.

| Where | What it is | Gameplay |
|---|---|---|
| Centre | ruined two-storey house with a cellar | keys (bedroom), battery (cellar); breaches in the walls, hole in the floor |
| West | barn with cages, hayloft, cowshed | cages for captured players; spare wheel (hayloft); fan belt (cowshed) |
| East | garage with the pickup, padlocked gate | repair the pickup, exit off-road |
| North | **slaughterhouse** (X 80..92, Y 88..97) with a locked basement, rusted silo (112, 92), rotten combine (38, 93), haystacks | **jack** is on the workbench in the slaughterhouse; hiding places in the silo, under the combine, behind the stacks |
| Fence | 8 collapsed sections plus the hole in the south (main entry from the corn) | you can step out into the corn, but beyond the safe zone It catches you |

The routes loop around the buildings, so you can always shake the farmer by circling the house, the cowshed or the haystacks. The trip from the north (jack) and from the west (wheel, belt) to the pickup always crosses the open centre of the yard.

## House: dead and ruined

- **Entrance.** From outside it looks like there is only one: the east door off the porch. The back door is boarded up.
- **Ways out through holes:**
  - breaches west (pantry), south (living room) and east (bathroom), each with a rubble ramp;
  - holes inside between rooms;
  - a hole in the floor of the 2nd floor down into the pantry, with a collapsed roof above it.
- **Nothing is in its place:** furniture overturned, drawers on the floor, shelves rotten and collapsed.
  - On the walls: brick patches in the gaps of fallen plaster, and peeled wallpaper strips hanging off the walls (3D).
  - Rugs, curtains, dishes and anything that felt cosy are gone.
- **Jars are now 3D:** dirty glass with murky meat inside, or broken with the meat spilled out. There are not many of them, on rotten shelves in the pantry, the cellar and the kitchen.
- The farmer sleeps on a mattress by the stove in the kitchen. His bedroom has an iron bed and a wardrobe you can hide in. The "altar" of skulls is now in the gore layer; the candles stay in the main file.

## Cowshed and the "heads"

- **9 carcasses** `cow_carcass_01..09`.
  - They lie down and rot, with meat still on them: torn sides, ribs, entrails, hide in tatters.
  - Two are almost bare bones, two are almost whole.
  - Most stalls are empty. One carcass has spilled into the aisle, and players have to walk past it.
- **Heads** are separate child objects, `cow_carcass_NN_head`:
  - the origin is at the neck, the snout points along local +X;
  - the default pose is lying on the floor.
- **The effect:**
  - when a player enters `zone_cowshed_heads` (a box; the node's scale = its half-extents), all heads turn toward the player over 0.3–0.5 s, hold the look for 1–2 s, then go back;
  - store the original rotation in `_ready()`;
  - `trigger_cowshed_heads` is at the entrance.
- Collision for the carcasses: `farm_cowshed_carcasses-colonly`.

## Slaughterhouse and the locked basement

- **Slaughterhouse.**
  - Brick, with a wide doorway to the south (one door leaf torn off) and a roof with a hole.
  - Inside: a hook rail, a steel table, a scalding vat, a workbench with the **jack** (`item_jack`, `prop_jack`), chains, and a drain in the floor.
  - Crows on the roof: `marker_crow_01..03` (noise while you look for the jack).
- **Basement door.**
  - `farm_basement_door` is steel, with collision, so it is **locked**. It is wrapped in a chain with a padlock: `prop_basement_padlock`, marker `marker_basement_door`.
  - You cannot get in until the story allows it.
- **Basement** (floor Z −3.0, X 78.5..93.5, Y 83..97.5), damp and rotten:
  - wet concrete, puddles, drains, rusty pipes, columns, a hook rail;
  - steel tables, a vat of sludge, a chair with straps, a barred cell (`cage_basement_door`);
  - **4 wall chains with shackles**: `marker_basement_captive_01..04`;
  - spawn points `marker_basement_spawn_01..04` (where the farmer throws everyone he has caught);
  - **ventilation grate** `farm_basement_vent_grate-colonly` + `marker_basement_vent`: a possible escape route if the script needs one.
- **Stairs and lights:**
  - the stairs `farm_basement_stairs` + ramp `farm_basement_stairs_ramp-colonly` are walkable;
  - lights `light_d_basement_flicker`, `light_d_basement_2`, `light_d_basement_3_flicker`.
- The blood, meat on the hooks and on the tables, the bones and the jars are in the gore layer.

## Zones and It

- `zone_farm_safe` — the yard plus ~12 m, including the spawn. Safe.
- `zone_it_warning` — the yard plus ~24 m.
- **Idea for the code:**
  - outside `zone_farm_safe`, the corn starts rustling;
  - outside `zone_it_warning`, It comes out of the nearest `it_corn_spawn_01..10` and kills;
  - while the pickup is driving away, the zones are off.
- Its patrol around the fence: `it_fence_patrol_01..08`.

## Items (5)

| Item | Marker / object | Where |
|---|---|---|
| Battery | `item_battery` | cellar of the house, table |
| Spare wheel | `item_spare_wheel-col` + `item_spare_wheel_spot` | hayloft |
| Jack | `item_jack` + `prop_jack` | **slaughterhouse**, workbench |
| Fan belt | `item_fanbelt` + `prop_fanbelt` | cowshed, workbench |
| Keys | `item_keyring` | key rack by the bedroom door, 2nd floor |

## Hiding places (12; плюс 10 новых в v9 — см. выше)

| Where | Markers |
|---|---|
| House | `hide_bedroom_wardrobe`, `hide_under_stairs`, `hide_pantry`, `hide_closet`, `hide_ruined_room` |
| West buildings and garage | `hide_hayloft`, `hide_cowshed_stall`, `hide_barn_sacks`, `hide_garage_shelf` |
| North | `hide_silo` (inside the silo), `hide_combine`, `hide_haystack` |

Removed (along with the vegetable garden, greenhouse, chicken coop, well and outhouse): `hide_greenhouse`, `hide_outhouse`, `hide_coop`, `marker_chickens`, `marker_well`.

## Lights (14; плюс 4 новых в v9 — см. выше)

- **House:** `light_d_house_kitchen`, `light_d_house_cellar_flicker`, `light_d_house_porch_flicker`, `light_d_house_altar_flicker`.
- **West and garage:** `light_d_barn_flicker`, `light_d_cowshed_14`, `light_d_cowshed_30_flicker`, `light_d_garage`, `light_d_garage_gate_flicker`.
- **Slaughterhouse and basement:** `light_d_slaughter_flicker` and the three basement lights.
- **Yard:** `light_s_farm_yard`.

## Checked in Godot 4.7.2

- **Import:** both files import without errors; the demo with the gore layer loads.
- **Markers:** 69 of 73 have a floor under them. The other 4 are intentional: keys on the wall, wheel, cellar hatch, hole in the floor.
- **House:**
  - breaches, holes between rooms, the drop into the pantry, both staircases and the cellar all work;
  - the back door is closed.
- **North:**
  - you can walk into the slaughterhouse and the silo, and through the fence gaps;
  - the basement door is locked; the basement stairs are walkable (checked by ray).
- **Map edge:** no rays escape (0 of 48).

About 121k triangles in the main file. The gore layer is a separate file of ~1.5 MB.
