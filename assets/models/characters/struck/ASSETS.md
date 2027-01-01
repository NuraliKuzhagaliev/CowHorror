# CowHorror. Зачёркнутые и лишний

Четыре фигуры для засад (`docs/SCARES.md`, раздел 8). Скелет общий, `rig_human`; рисунок у каждой свой, 256 × 256, около 2100 треугольников.

| Файл | Кто | Клипы |
|---|---|---|
| `char_vet.glb` | 0404, ветеринар. Висит за левую ногу; в файле стоит прямо, вниз головой его ставит игра | `vet_hangs`, `vet_grabs` |
| `char_post.glb` | 0405, почтальон. `mouth_open` у него растягивает улыбку | `post_leans`, `post_greets` |
| `char_bride.glb` | жена фермера, видна только в зеркале; фата отдельно (`bride_veil`) | `bride_waits`, `bride_slaps` |
| `char_nobody.glb` | лишний и 0407 «без имени» (от него видна одна рука, `nobody_arms`) | `nobody_stands`, `nobody_runs`, `nobody_covers`, `nobody_rides`, `nobody_looks_left`, `nobody_looks_right`, `nobody_under` |

Формы лица: `mouth_open`, `eyes_wide`, `eyes_shut` (включает `ScareFace`). У `char_nobody` глаз нет, под кожей открывается рот с нитями кожи.

Своя работа, скрипты `tools/scares/build_struck.py` и `tools/scares/struck_clips.py` (Python), с помощью Claude. Чужих материалов и фотографий нет.
