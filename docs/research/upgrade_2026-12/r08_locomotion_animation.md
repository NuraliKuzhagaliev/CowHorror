# R08. Craft: believable walking on a tiny budget

**Кратко (6 строк)**
1. Главное правило из измерений бегунов: с ростом скорости длиннее становится шаг, а частота почти не меняется. У нас наоборот: шаг всегда 1,5 м, меняется только скорость проигрывания. Поэтому «ходьба» похожа на замедленный бег, а спринт на перемотку. Это чинится кодом, без новых анимаций.
2. Походки можно брать бесплатно и законно: 100STYLE (CC BY 4.0, 100 стилей, у каждого есть вперёд, назад, вбок и бег) и библиотеки Quaternius (CC0). Нельзя: LaFAN1. Не советую: ActorCore, HY-Motion, бесплатный DeepMotion.
3. Обычная корова в главной сцене (выходит под фонарь) перебирает ногами примерно в 1,5 раза чаще настоящей: 70 циклов в минуту против 43–45. Нужен один тяжёлый медленный шаг.
4. Великан на ферме уже ходит правильно по физике, частоту шага трогать не надо. Не хватает лестниц и запаздывания тела. Коровьи клешни, наоборот, надо замедлить в 2–4 раза.
5. «Рваная» анимация (12–15 поз в секунду) друзьям противопоказана: ноги будут скользить на 25 см за позу. Её место у исхудавшего фермера в туннелях. А походка Садако делается так: берём запись ходьбы назад и проигрываем наоборот.
6. Качка камеры при сильном страхе идёт на частоте 0,2 Гц, это самая укачивающая частота по исследованиям. Её надо увести с этой частоты и уменьшить.

---

## 0. How this was done

Date: 2026-12-28. Outside research plus reading of our code (commit of the `p23-station` worktree). Godot and Blender were not started, nothing was downloaded.

| Mark | Meaning |
|---|---|
| **[read]** | I opened the page and it says so |
| **[second-hand]** | Only a search summary or somebody else's description. The page itself was blocked or not opened |
| **[code]** | Read in our code, file and line given |
| **[calc]** | My arithmetic from the numbers named |
| **[guess]** | Judgement. Needs the owner's eye |

Pages were read through a tool that summarises them, so numbers should be checked once more before they go into a contract or a credits file.

The inside audit of movement is `a04_locomotion.md` (measured clips, list L01-L23). This note does not repeat it. It adds: where to get clips, the numbers of real people and animals, what the engine offers, and a pipeline. Two corrections to it are in section 11.

Size of work: **S** = a few constants or one small script. **M** = a new module with tests and captures. **L** = several modules or a lot of art.

---

## 1. What we have, in one table

| Body | How it moves now | Verdict |
|---|---|---|
| Alina, Danil, Kira, Arman, cashier | baked clips on `rig_human`, play rate = speed / drawn speed, clamped 0.5-1.8 (`human_rig.gd:47-52, 111-114`) | feet do not slide straight ahead, but the wrong thing changes with speed (section 2) |
| Timur | old rig without feet | see a04 L04 |
| Farmer, chapter 2 | `GiantStride`: the whole pose is worked out from his real speed | right by physics (section 6) |
| Cow, ordinary | baked walk 1.2, trot 3.5, run 6 m/s (`zorka_clips.gd:58-73`) | feet match the ground, steps too quick and short (section 5) |
| Cow, claws 5 m long | `run_spider` + `ZorkaLegGrowth` | far too quick (section 5) |
| Dog, herd | stiff pieces swung as diagonal pairs at every speed (`stray_dog.gd:518-524`, `limb_animator.gd:96-102`) | a trot even when it walks |

---

## 2. The most useful finding: change the stride, not the play rate

### 2.1 What real people do

**Running** [second-hand, abstract of a 2019 study with wearables, 256 runners; the page itself was blocked]: strides per minute = 75.01 + 3.006 x speed, for 1.64-4.68 m/s. The number of steps hardly changes. The step gets longer.

**Walking** [second-hand, table of a 2007 study]: 1.00 m/s = 101 steps a minute, 1.32 m/s = 118, 1.87 m/s = 141.

**Border between walking and running:** about 2 m/s, at a Froude number (speed² / (gravity x leg length)) of about 0.5 [read, Wikipedia]. For our bodies with hips at 0.93 m that is 2.1 m/s [calc]. Our "walk" of 3.74 m/s has 1.5: physically a jog. No walking clip can ever look right at that speed.

### 2.2 Compare [calc]

| | Real runner, steps a minute | Our legs | Our footstep sound | Real step | Our step |
|---|---|---|---|---|---|
| "walk" 3.74 m/s | 172 | 150 | **249** | 1.30 m | 1.50 m |
| sprint 5.2 m/s | 181 (a little outside the measured range) | **208** | **250** | 1.72 m | 1.50 m |
| with a battery 2.62 | 166 | **105** | 175 | 0.95 m | 1.50 m |
| Arman to the tree 2.55 | nobody walks at this speed; the fastest measured walk is 141 at 1.87 m/s | **216** | - | - | 0.71 m |

So our step is always 1.5 m and the film runs slower or faster. At 3.74 it is a run in light slow motion, with a battery it is strong slow motion, at a sprint it is fast-forward. The eye knows this at once.

### 2.3 The rule for our code

For a clip drawn at speed `v0` with `n0` steps a minute:

- `rate = n(v) / n0`, where `n(v)` is the real cadence (table above)
- `stride_scale = (v / v0) / rate`

With the `run` clip we already have (4.5 m/s, 180 steps a minute):

| Speed | rate now | rate new | stride scale new |
|---|---|---|---|
| 2.62 (battery) | 0.58 | 0.92 | 0.63 |
| 2.99 (bike by the bars) | 0.66 | 0.93 | 0.71 |
| 3.74 | 0.83 | 0.96 | 0.87 |
| 5.2 | 1.16 | 1.01 | 1.15 |

Unreal has the same thing as a standard node, Stride Warping: stride scale = speed of the body / speed of the clip, with a clamp [read]. We do not need the node. `FootPlanter` already solves both legs each frame: multiply the ankle's distance ahead of and behind the hip by `stride_scale` before the solve, and let the hips sink a little when the scale is above 1. **Size S to M, no new clip.** Below about 0.7 it will look like shuffling: right for a battery, not for a free jog.

### 2.4 One clock

Legs, step sound and camera bob count on their own today (a04 L11). One small object per body should own the phase:

- in: speed, direction, crouched, on the floor
- `phase += speed * delta / stride_length`
- out: clip position, step sound at the moment the foot lands, camera bob, sway of the thing in the hand, chest against hips, foot lock

`GiantStride._advance` (`giant_stride.gd:143-151`) already does exactly this, with a `foot_down` signal. It is the pattern to copy.

New step lengths for `footstep_emitter.gd:11`: walk **1.30** (now 0.90), sprint **1.72** (now 1.25). Fewer steps a second means fewer noises for the monsters: keep the radius, run the hearing tests.

---

## 3. Where to get clips: licences

"Paid game" = may we ship it in a game for $2.99.

| Source | Licence | Paid game | What is in it for us | Watch out |
|---|---|---|---|---|
| **[100STYLE](https://www.ianxmason.com/100style/)** | CC BY 4.0 [read, also on [Zenodo](https://zenodo.org/record/8127870)] | **Yes, with a credit line** | 100 styles. Each has forward, backward and sideways, walking and running, idle, transitions. 60 fps, 28 bones, BVH. Styles named InTheDark, Followed, OnPhoneLeft, Heavyset, Rushed, LimpLeft, BigSteps, SwingShoulders, Old, StartStop | unedited recordings of one actor; archive 1.5 GB; clean the feet ourselves |
| **[Quaternius library 1](https://quaternius.com/packs/universalanimationlibrary.html)** | CC0 [read] | **Yes** | 120+ clips, 45 free; 8 directions, jog, sprint, crawl, push, sit, death. [30 fps since v2.1, left foot first in all directions since v3.0](https://quaternius.itch.io/universal-animation-library) | which clips are in the free part is not written. Full set from $9.99 |
| **[Quaternius library 2](https://quaternius.itch.io/universal-animation-library-2)** | CC0 [read] | **Yes** | the free part names WALK_CARRY, IDLE_CARRY, IDLE_LANTERN, OVERHAND_THROW, IDLE_TALKING_PHONE, CLIMB_UP_1M, KNOCKBACK, LAYFACEUP, ZOMBIE_WALK_FWD, COUGHING | the names come from a picture on the page: check after download |
| Mixamo | Adobe terms | Yes [second-hand: [Adobe's page](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html) answers 403; [forum FAQ](https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400) of 2022 read] | very many clips | needs the owner's Adobe login; raw files must not leave the team. We do not need it any more |
| [CMU](https://mocap.cs.cmu.edu/) | own terms | Yes, no reselling of the data [second-hand: the site timed out, [quoted here](https://rancidmilk.itch.io/free-character-animations)] | 2000+ recordings | jittery, no fingers; the packer himself says not game-ready |
| Kenney characters | CC0 [second-hand] | Yes | only idle, run, jump | nothing we lack |
| [Mesh2Motion](https://github.com/Mesh2Motion/mesh2motion-app) | code MIT, art CC0 [read] | Yes | browser tool, GLB in and out; four-legged rigs [second-hand] | [one article](https://cgworld.jp/flashnews/01-202608-Mesh2Motion.html) says licences differ per model [second-hand]: check each |
| **[LaFAN1](https://github.com/ubisoft/ubisoft-laforge-animation-dataset)** | CC BY-NC-ND [read] | **No** | - | non-commercial and no changes |
| [ActorCore](https://www.reallusion.com/Content/EULA/EULA.htm) | Reallusion EULA of 1 Nov 2026 [read] | only with a Standard licence | - | content must be packed so that nobody can take it out; separate DLC needs an Enterprise licence. Not worth it |
| [Kimodo-SOMA](https://huggingface.co/nvidia/Kimodo-SOMA-RP-v1.1) (text to motion) | [NVIDIA Open Model License](https://www.nvidia.com/en-us/agreements/enterprise-software/nvidia-open-model-license/): commercially usable, no claim on the output [read] | Yes | up to 10 s, 30 fps, 30 joints, can follow poses and a path | [about 17 GB of video memory, or under 3 GB with the text part on the processor](https://raw.githubusercontent.com/nv-tlabs/kimodo/58e781898b3d7e328a676a75d3e338c45dce3ad9/README.md). Not on this laptop now |
| [HY-Motion 1.0](https://github.com/Tencent-Hunyuan/HY-Motion-1.0/blob/master/License.txt) | Tencent [read] | **Avoid** | - | the licence does not cover the EU, the UK and South Korea |
| [SAM 3D Body](https://github.com/facebookresearch/sam-3d-body) (picture to pose) | SAM License [read] | unclear: my reading found no word on commercial use | - | works on single pictures, not video |
| [Rokoko Vision](https://rokoko.com/pricing/) (video to motion) | own terms | **not settled** | free plan: 30 s of video a month, FBX export [read] | terms were changed in July 2026, I could not open them |
| DeepMotion free plan | own terms | **No**, personal use only [second-hand] | - | - |

**Decision I recommend:** 100STYLE for gaits, Quaternius for everything that is not a gait (throw, fall, carry, get up). Our own Blender scripts only for what neither has. No Mixamo, no AI tools for now.

Credit line for `CREDITS`: "The 100STYLE Dataset - Ian Mason" (the page's own example) plus the licence name and "modified".

---

## 4. Getting a foreign clip onto our skeleton

### 4.1 Three ways

| Way | Works for us? | Why |
|---|---|---|
| Godot import with `BoneMap` + `SkeletonProfileHumanoid` | **No** | Its main option, [Overwrite Axis](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/retargeting_3d_skeletons.html), rewrites the rest pose of the bones [read]. Our hands, grips and `RigMeasure` are built on those rests [code] |
| [`RetargetModifier3D`](https://docs.godotengine.org/en/stable/classes/class_retargetmodifier3d.html) while playing | **No** | Needs a second, hidden parent skeleton for every body, and names from a profile. It writes over the target's pose, so all our layers would have to hang below it [read] |
| **Bake in Blender by script, once** | **Yes** | The game gets a normal clip. The way in already exists: a small `.glb` with only the clip is added to the library at start (`arman_npc.gd:252-260`), and `build_panic_run.py` shows the export |

### 4.2 The script, step by step

1. Read the BVH, cut the T-poses off with the dataset's `Frame_Cuts.csv`.
2. Table of about 20 bone names, theirs to ours. Fingers, `camera`, `hand_item`, `bike_seat` are not touched.
3. For each frame and bone, in **world space**: `target = source_now x source_rest⁻¹ x target_rest`. Copying local rotations twists the limbs. First bring both rests to the same pose: theirs is a T-pose, ours an A-pose.
4. Hips: height and sway x (our leg / their leg).
5. Find one clean cycle from left foot down to left foot down. Turn the drift out, blend the last 6 frames into the first.
6. **Feet:** where a source foot is on the ground, hold ours on one spot with a two-bone solve. This step is what `build_panic_run.py` lacks, and why Arman's panic run skates (a04 L09).
7. Resample to 30 fps. Start on left foot down, always.
8. Write a line of data: speed, cycle seconds, when each foot lands and leaves. The clock of 2.4 and the foot lock read it.
9. Render from the side with a ruler on the floor and look.

Blender is 5.3.1 here. Since 5.0 `action.fcurves` is gone, curves live in channelbags of a slot [second-hand, [API change log](https://docs.blender.org/api/5.0/change_log.html)]. Inserting keys on pose bones, as our scripts do, is not affected as far as I know.

All five human bodies share the skeleton, so one clip serves five (a04). Timur must be moved to `rig_human` first.

**Try three clips before planning on it:** Neutral forward run, Neutral backward walk, WALK_CARRY.

---

## 5. Four legs

### 5.1 How a cow walks

- 1.2 m/s, **43 strides a minute, stride 1.68 m**, front foot on the ground 67 % of the time, hind foot 64 % [second-hand, abstract, treadmill, 10 cows].
- Another study of 17 cows: a foot stands 0.87 s, 66 % of the stride; three feet carry her about 16 % of the time, two diagonal feet 11 % [[read](https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0253479)]. That gives a stride of 1.3 s, about 45 a minute [calc]. The two studies agree.
- Most animals walk hind foot, then the front foot of the same side [[read](https://www.originalwisdom.com/wp-content/uploads/bsk-pdf-manager/2019/03/Hildebrand_1980_The-Adaptive-Significance-of-Tetrapod-Gait-Selection.pdf)].
- **Footfalls: left hind 0 %, left front 25 %, right hind 50 %, right front 75 %.** No source gives the 25 % for cattle. I tested it: with 64 % and 68 % on the ground it gives 11 % on diagonal pairs and 7 % on same-side pairs. The study reports 11 % and (it seems) 8 % [calc].
- Trot: diagonal pairs, 0 % and 50 %. Gallop: large, heavy animals mostly use the transverse one, like the horse; cattle are not in that table [read, [Biancardi and Minetti](https://www.originalwisdom.com/wp-content/uploads/bsk-pdf-manager/2019/10/Biancardi-and-Minetti_2012_Biomechanical-determinants-of-transverse-and-rotary-gallop-in-cursorial-mammals.pdf)], so for a cow it is a [guess].

Free moving reference: Muybridge's plates of 1887, 669-671 "Ox; walking" and [672 "Ox; trotting"](https://www.nga.gov/artworks/220346-plate-number-672-ox-trotting), marked public domain by the National Gallery of Art [second-hand].

### 5.2 Our cow [code + calc]

| | Speed | Our strides a minute | Real cow |
|---|---|---|---|
| Clip `walk` as drawn (0.933 s) | 1.2 | 64, stride 1.12 m | 43, stride 1.68 m |
| **She comes under the lamp** (`cow_reveal.gd:146`) | 1.3 | **70** | about 45 |
| Ordinary walk (`zorka.gd:26`) | 1.8 | 96 | about 50 [guess] |

The feet do not slide, so no check has caught it. But 1.7 m of cow with the step rate of a calf looks light. And in the reveal nobody can look away or walk, the view narrows to 25 degrees on her, and she takes her only calm steps of the game. She must be **perfectly ordinary and heavy** there, or the claws lose their contrast.

**Fix:** one new clip `walk_heavy`: cycle 1.40 s at 1.2 m/s, stride 1.68 m, footfalls 0/25/50/75, feet solved to the ground. S to M. First look at the present clip from the side: whether its legs go in diagonal pairs I could not see without Blender.
Hoof sound (`cow_voice.gd:52`): one step each 0.85 m; four feet in 1.68 m make 0.42 m.

### 5.3 The cow on claws

Bodies of different size move alike when speed² / (gravity x leg) is the same. Time then stretches with the root of the size. Her legs stand 4 m high, a horse's about 1.4 m [guess], so everything should be about 1.7 times slower than a horse.

| Her speed | Now | Should be [calc, rough] |
|---|---|---|
| 5.9 m/s | 1.85 strides a second | about 0.8, stride 7 m |
| 14 m/s | 4.4 | about 1.2, stride 12 m |

This is where "insect, not giant" (`a11_monsters.md`) comes from. a04 L15 proposes two steps a second: the same answer from another side. With 5 m legs a step of 6 m is possible: at a hip height of 4 m a claw can reach 3 m ahead and 3 m behind.

### 5.4 Dog and herd

Both swing diagonal pairs at every speed. For the dog below 1.6 m/s: use the 0/25/50/75 order. That is one line per leg in `stray_dog.gd:520-524`. A real skeleton for the dog (a04 L18) stays the proper fix. The herd stands: leave it.

---

## 6. The giant

By the same rule our farmer (hips at 1.65 m) should go from walking to running at 2.8 m/s and take fewer steps than a man [calc]:

| | Ours, steps a minute | Should be |
|---|---|---|
| walk 2.4 m/s | 101 | 104 |
| run 5.4 m/s | 135 | 131 |
| walk becomes run | 3.0-4.8 m/s | from 2.8 |

**He is right. Do not slow his legs down "to make him heavier".** What makes mass, from Weta's animation supervisor on *Rampage* [[read](https://www.vfxvoice.com/weta-digital-gives-weight-to-the-giant-monsters-of-rampage/)]: big creatures may be quick, but need time to gain speed and time to lose it, and a stop runs slowly through the body.

For us, only in the drawn pose, his real speed stays (the owner removed his stops on purpose after the playtest of 21 December, `farmstead_farmer.gd:14-15`):

1. Start: the trunk leans 0.25 s before the first big step. Stop: the trunk goes on 10-15 degrees and swings back over 0.6 s.
2. Each landing: belly, hat and lantern follow 0.1 s late and settle.
3. When he loses somebody he takes two more long steps before he stands.
4. Stairs: a ray for each foot (a04 L16).

Godot's `SpringBoneSimulator3D` would do point 2 for free, but its page warns that [a scaled skeleton will not behave](https://docs.godotengine.org/en/4.7/classes/class_springbonesimulator3d.html) [read], and he is scaled 1.5 (`giant_rig.gd:10`). So do it in `GiantStride`. For the cow's tail and ears the node is fine.

---

## 7. What makes a gait uncanny

| Example | What they did | Where in our game |
|---|---|---|
| Sadako, *Ringu* | The actress [walked backwards, jerkily, and the film was played in reverse](https://en.wikipedia.org/wiki/Rie_In%C5%8D) [read] | **100STYLE has backward walking for every style. Play it in reverse and the body goes forward with planted feet and wrong timing.** The tall shadow in the dream of the lone tree (`dream_goal_camera.gd`, 1.7 m/s, human skeleton) |
| *It Follows* | [It comes at a walking pace, always, and knows where you are](https://en.wikipedia.org/wiki/It_Follows) [read] | the same shadow: never speeds up. The cow behind the fence |
| *Still Wakes the Deep* | [A bug stretched the creature's parts; they kept it as the style](https://gamesradar.com/games/horror/still-wakes-the-deeps-creature-movements-were-created-by-a-technical-glitch-and-they-were-so-good-it-immediately-unnerved-everyone) [second-hand] | cow with claws: one claw overshoots by 0.5 m for 3 frames and is back, once in 6-10 steps |
| Silent Hill nurses, *Homecoming* | Jerky, "as if frames were missing" [second-hand] | the starved farmer on all fours (section 8) |
| Mr. X, *Resident Evil 2* | His steps [are not recorded footsteps](https://www.pcgamer.com/resident-evil-2s-director-talks-mr-xs-ai-scary-footsteps-and-the-dmx-mod), they sound heavier than a man could [second-hand] | the farmer's step: low thud + floor creak |

Emotion in a walk [second-hand, reviews of gait studies]: anger = larger swings of the joints, and faster. Fear = small swings, quick short steps.

**Rule:** a monster breaks **one** law at a time (time, or size, or rhythm). A person or an ordinary cow breaks none. If friends move badly, players cannot see that a monster moves wrongly. This is the strongest reason to repair the friends first.

---

## 8. Stepped animation: is it "PS1"?

**Not really.** The engine of *Tomb Raider* ran at 30 frames a second and [filled the frames between keys smoothly](https://opentomb.github.io/TRosettaStone3/trosettastone.html) [read]. Stepped poses are the look of drawn anime (*Guilty Gear Xrd*, [second-hand](https://www.famitsu.com/news/201508/27087024.html)) and of stop motion: Blender Studio's *DOGWALK*, made in Godot, animates on every second to fourth frame ([second-hand](https://studio.blender.org/blog/animations-for-dogwalk/)), and [the team met obscure import problems with it](https://godotengine.org/article/godot-showcase-dogwalk/) [read].

**Why it is dangerous for friends** [calc]. The body glides at 60 fps, the pose waits. The planted foot is dragged along until the next pose:

| Speed | 30 poses/s | 15 poses/s | 12 poses/s |
|---|---|---|---|
| 1.4 m/s | 5 cm | 9 cm | 12 cm |
| 3.74 m/s | 12 cm | **25 cm** | 31 cm |
| 5.2 m/s | 17 cm | 35 cm | 43 cm |

People notice foot sliding below [2.1 cm in most conditions](https://diglib.eg.org/handle/10.2312/SCA.SCA11.287-294) [second-hand, abstract]. The same study: viewers always liked the repaired motion better, however strong the repair.

**So:** friends, Arman, the cashier, the ordinary cow: never stepped. The starved farmer in the tunnels: 10-12 poses a second, **and his drawn place steps together with the pose**, so nothing slides. Hearing and catching use the true body. `GiantStride` already has the twitches (`_jerk`). A flag in one file, S. How it looks is a [guess] until somebody sees it.

In Godot: `callback_mode_process = MANUAL` and `advance()` for clips, the same on `Skeleton3D` for the layers [read, [mixer](https://docs.godotengine.org/en/4.7/classes/class_animationmixer.html), [skeleton](https://docs.godotengine.org/en/4.7/classes/class_skeleton3d.html)].

---

## 9. What Godot 4.7.2 offers, and what we need of it

| Feature | Since | For us |
|---|---|---|
| **Blend spaces with cyclic sync** (`SYNC_MODE_CYCLIC_MUTABLE`, `_CONSTANT`): walk, jog, back and side clips of different length stay foot to foot | [4.7](https://docs.godotengine.org/en/4.7/classes/class_animationnodeblendspace2d.html) [read] | **Yes**, once there are several gaits. Solves "every clip starts from its first frame" (a04 L13) |
| `TwoBoneIK3D` and the other solvers | [4.6](https://godotengine.org/article/inverse-kinematics-returns-to-godot-4-6/) [read] | No. Ours (`FootPlanter`, `InteractionPose`) works, is tested, and also depends only on the target |
| `LookAtModifier3D` with soft limits | 4.4; in 4.7 [`relative` became false by default](https://docs.godotengine.org/en/latest/tutorials/migrating/upgrading_to_godot_4.7.html) [read] | No, `HeadLook` does it |
| `SpringBoneSimulator3D` | 4.5 per the article above | cow's tail, ears; not the giant |
| Ready-made foot lock | not found in any version | write it (below) |

An idea to test first, untried: `_CONSTANT` with `cyclic_length = 1.0` and manual processing. Then `advance(phase step)` makes the tree's time equal to our phase, and all clips follow our clock. Standing still, breathing must then come from code, because the tree's time stops.

**Foot lock** (goes into `FootPlanter`): when the clock says the foot is down, remember its world place. Hold the ankle there until the clock says it leaves, or until it is 0.18 m off (then let go over 0.1 s). Use the drawn transform (`RigMeasure.shown`), not the tick's, or the foot trembles. It also cures the turn on the spot: a foot stays until the body is 45 degrees ahead, then steps.

**Sideways and back.** Unreal's [Orientation Warping](https://dev.epicgames.com/documentation/en-us/unreal-engine/pose-warping-in-unreal-engine) turns the hips to the way of travel and the spine back, and covers every direction from one forward clip [read]. For us: hips up to 60 degrees, beyond that the clip backwards. The same fix as a04 L03: now with a known precedent.

---

## 10. First person: body and camera without nausea

- Microsoft's guideline 117: avoid bob, shake and weapon sway, or let people switch them off. *Elder Scrolls Online* has a slider for the bob [[read](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117)]. We have on/off for the bob and a setting for the shake. **Make the bob a slider 0-100 %.**
- Seeing a whole body strengthens the feeling of walking more than hands and feet alone [[read](https://www.frontiersin.org/journals/virtual-reality/articles/10.3389/frvir.2021.654088/full), in a headset]. The own body is worth the trouble.
- I found **no study** that gives a safe bob height for a flat screen. Ours, 1.5 cm at 2.4 Hz, is small [code]. Keep it, only tie it to the clock.
- **Frequency matters.** Moving pictures make people sick most at **0.2-0.4 Hz**; real motion is worst at about 0.2 Hz [second-hand, Diels and Howarth 2013 and others; tested for motion ahead and back, not for tilting].

**Our problem** [code]: above 70 fear the view tilts by up to 3.5 degrees at `SWAY_SPEED = 1.3` radians a second (`stress_fx.gd:21-24, 181`) = **0.21 Hz**, exactly there, and for as long as the fear lasts. **Fix:** 1.2 degrees at about 0.8-1.0 Hz, tied to the heartbeat that is already heard, and let it come in waves of 3-4 s instead of all the time. S. Evidence is medium: another axis, but the same band in several studies. The tiredness sway is 0.64 Hz, fine.

Same reason: never add a slow "breathing" camera. Breathing is 0.2-0.3 Hz. Put it into the body, not the eye.

**Head and eyes of others.** Eyes do most of small turns; the head joins from about 20-25 degrees and more above 70; to a sound the head goes first [second-hand, lab studies]. Our eyes are painted on. So: under 15-20 degrees an NPC does not turn the head at all, else head, then chest 0.1 s, then feet 0.3 s [guess for the times]. To a scream behind: head at once.

---

## 11. Corrections to our older notes

| Note | Says | Better |
|---|---|---|
| `a04_locomotion.md` section 3 | the ordinary cow is "good, leave" | only the sliding is good. The step rate is 1.5 times too high, and it is in the key scene |
| `a04` section 9 | content of the free CC0 library unknown | library 2 names carry, lantern, throw, phone, climb, knockback. Library 1: 45 clips, names not published |
| `research/02_ps1_visuals.md:86` | Quaternius is no longer CC0 | [per kit](https://quaternius.com/faq.html); both animation libraries say CC0 [read] |
| `ART_AUDIO.md:189-196`, `RISKS_BUDGET.md` R20, A05 | Mixamo is the plan | not needed |
| `camera_feel.gd:17` | "one step every 0.8 m" | one wave is 1.57 m |

---

## 12. Comparison of approaches

| Approach | Looks | Cost for us | Use for |
|---|---|---|---|
| Clip x play rate (now) | right only near the drawn speed | 0 | - |
| **Stride scale + one clock** | right cadence at every speed | **S-M** | everybody, first |
| **Hips to the way + foot lock** | all directions, turns, stops | **M** | everybody, second |
| **100STYLE / Quaternius baked in Blender** | human weight, 100 characters | M once, then S per clip | third |
| Keys from sine waves in a script | puppet, feet skate | S per clip | only with solved feet, for what libraries lack |
| Whole pose worked out in code | excellent for one odd body | L per body type | giant (done). Not for five people |
| Mixamo | good | S, but login and no raw files in public | reserve |
| Video to motion | personal, jittery | M cleaning per clip, terms unclear | not now |
| Text to motion | unknown to us | hardware | maybe later |
| Motion matching, physics bodies | best | L | no |

## 13. Recommended pipeline

1. **Numbers** (S): step lengths of the sound, fear sway, Arman's last walk 1.6-1.8 m/s, claws slower.
2. **Clock + stride scale** (M) in `FootPlanter` and a new small `GaitClock`. No new art.
3. **Hips to the way + foot lock** (M).
4. **Timur onto `rig_human`** (a04 L04).
5. **Converter, three test clips, owner looks** (M). Go or no-go here.
6. Then in this order: jog, sprint, `walk_heavy` for the cow (may go earlier, it is alone), carry, throw, fall and get up, crawl.
7. **Fear and character** (S each): frightened walk, a different walk per hero.
8. **Monsters' wrongness** (S each): reversed walk, stepped crawl, stretched claw.

**Why friends do not need four different walks first:** clones in looks are noticed far more easily than clones in motion [second-hand, [McDonnell 2008](https://research.gold.ac.uk/id/eprint/15203)]. Our four look different. A small table (chest turn, hip drop, arm width, phase) is enough until step 7.

**How to know it is good:** side view, ruler on the floor, 30 fps: a planted foot moves under 2 cm; steps a minute within 10 % of the tables in 2.2 and 5.2; sound within 50 ms of the foot; the owner watches 40 s without being told and says who looks wrong.

---

## 14. Questions for the owner

1. **Slower walk in calm places?** He raised it from 2.8 to 3.74 by feel on 10 December, so this is only a question. At 3.74 nobody can ever be seen walking. *Phasmophobia* walks 1.6 and sprints 3.0 [second-hand, guides]. Possible middle way: 2.4 m/s only where nothing hunts (shop, bench, Arman's body), 3.74 elsewhere.
2. May 100STYLE be named in the credits? The licence demands it.
3. Fear sway: may it become smaller? It is his bar and his effect; the bar stays.

## 15. Gaps

- Not opened (blocked or timed out): Adobe's Mixamo page, CMU site, Rokoko's terms of July 2026, Blender Studio's articles, the running, treadmill, foot-sliding and motion-sickness papers themselves (abstracts or summaries only), Rosen's GDC talk (needs an account), *Still Wakes the Deep* article body.
- No source for: gallop of cattle, safe bob height on a flat screen, 25 % footfall lag of cattle (my own check).
- Not measured: footfall order in our cow's clips; how 100STYLE looks on our bodies; how fast its people walk.
- Nothing here was seen moving. All "looks like" lines about our game come from numbers.

## 16. Sources

**Licences and clips:** [100STYLE](https://www.ianxmason.com/100style/), [Zenodo](https://zenodo.org/record/8127870), [Quaternius 1](https://quaternius.com/packs/universalanimationlibrary.html), [itch 1](https://quaternius.itch.io/universal-animation-library), [Quaternius 2](https://quaternius.com/packs/universalanimationlibrary2.html), [itch 2](https://quaternius.itch.io/universal-animation-library-2), [Quaternius FAQ](https://quaternius.com/faq.html), [Mixamo forum FAQ](https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400), [CMU pack](https://rancidmilk.itch.io/free-character-animations), [Kenney characters](https://kenney-assets.itch.io/animated-characters-3), [Mesh2Motion](https://github.com/Mesh2Motion/mesh2motion-app), [LaFAN1](https://github.com/ubisoft/ubisoft-laforge-animation-dataset), [Reallusion EULA](https://www.reallusion.com/Content/EULA/EULA.htm), [Kimodo](https://huggingface.co/nvidia/Kimodo-SOMA-RP-v1.1), [NVIDIA licence](https://www.nvidia.com/en-us/agreements/enterprise-software/nvidia-open-model-license/), [HY-Motion licence](https://github.com/Tencent-Hunyuan/HY-Motion-1.0/blob/master/License.txt), [SAM 3D Body](https://github.com/facebookresearch/sam-3d-body), [its licence](https://raw.githubusercontent.com/facebookresearch/sam-3d-body/main/LICENSE), [Rokoko pricing](https://rokoko.com/pricing/), [DeepMotion plans](https://www.positioniseverything.net/tools/deepmotion-animate-3d/pricing/).

**Bodies:** [stride frequency of 256 runners](https://pubmed.ncbi.nlm.nih.gov/31079578/), [walking at three speeds](https://pmc.ncbi.nlm.nih.gov/articles/PMC1866234/table/T1), [walk to run](https://en.wikipedia.org/wiki/Transition_from_walking_to_running), [cows on a treadmill](https://www.thieme-connect.com/products/ejournals/pdf/10.15653/TPG-140517.pdf), [17 cows, PLOS ONE 2021](https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0253479), [Hildebrand 1980](https://www.originalwisdom.com/wp-content/uploads/bsk-pdf-manager/2019/03/Hildebrand_1980_The-Adaptive-Significance-of-Tetrapod-Gait-Selection.pdf), [Biancardi and Minetti 2012](https://www.originalwisdom.com/wp-content/uploads/bsk-pdf-manager/2019/10/Biancardi-and-Minetti_2012_Biomechanical-determinants-of-transverse-and-rotary-gallop-in-cursorial-mammals.pdf), [Muybridge 670](https://www.nga.gov/artworks/220581-plate-number-670-ox-walking), [Muybridge 672](https://www.nga.gov/artworks/220346-plate-number-672-ox-trotting).

**Perception and comfort:** [foot sliding](https://diglib.eg.org/handle/10.2312/SCA.SCA11.287-294), [clones](https://research.gold.ac.uk/id/eprint/15203), [sickness and frequency](https://repository.lboro.ac.uk/articles/journal_contribution/Frequency_characteristics_of_visually_induced_motion_sickness/9346865), [guideline 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117), [body and walking](https://www.frontiersin.org/journals/virtual-reality/articles/10.3389/frvir.2021.654088/full), [eyes and head](https://pmc.ncbi.nlm.nih.gov/articles/PMC3191847), [emotion in gait](https://arxiv.org/pdf/2003.11461).

**Engines:** [IK in Godot 4.6](https://godotengine.org/article/inverse-kinematics-returns-to-godot-4-6/), [blend space 4.7](https://docs.godotengine.org/en/4.7/classes/class_animationnodeblendspace2d.html), [upgrade to 4.7](https://docs.godotengine.org/en/latest/tutorials/migrating/upgrading_to_godot_4.7.html), [retargeting](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/retargeting_3d_skeletons.html), [RetargetModifier3D](https://docs.godotengine.org/en/stable/classes/class_retargetmodifier3d.html), [mixer](https://docs.godotengine.org/en/4.7/classes/class_animationmixer.html), [spring bones](https://docs.godotengine.org/en/4.7/classes/class_springbonesimulator3d.html), [Unreal pose warping](https://dev.epicgames.com/documentation/en-us/unreal-engine/pose-warping-in-unreal-engine), [Blender 5.0 changes](https://docs.blender.org/api/5.0/change_log.html).

**Style and horror:** [Tomb Raider formats](https://opentomb.github.io/TRosettaStone3/trosettastone.html), [DOGWALK](https://godotengine.org/article/godot-showcase-dogwalk/), [its animation](https://studio.blender.org/blog/animations-for-dogwalk/), [Guilty Gear Xrd](https://www.famitsu.com/news/201508/27087024.html), [Sadako](https://en.wikipedia.org/wiki/Rie_In%C5%8D), [It Follows](https://en.wikipedia.org/wiki/It_Follows), [Still Wakes the Deep](https://gamesradar.com/games/horror/still-wakes-the-deeps-creature-movements-were-created-by-a-technical-glitch-and-they-were-so-good-it-immediately-unnerved-everyone), [Homecoming](https://www.gamesradar.com/silent-hill-homecoming-exclusive-movies), [Mr. X](https://www.pcgamer.com/resident-evil-2s-director-talks-mr-xs-ai-scary-footsteps-and-the-dmx-mod), [Weta on giants](https://www.vfxvoice.com/weta-digital-gives-weight-to-the-giant-monsters-of-rampage/), [indie procedural animation, GDC 2014](https://www.gdcvault.com/play/1020049/Animation-Bootcamp-An-Indie-Approach), [Phasmophobia speeds](https://progameguides.com/phasmophobia/all-ghosts-moving-speeds-in-phasmophobia/).
