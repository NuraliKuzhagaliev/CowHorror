# What of these notes was checked, by whom and how

Date: 2026-12-28, code at `67033c4`. The plan that follows from the notes: `docs/UPGRADE_PLAN.md`.

## Second reader (separate agent, first run)

a01, a03, a07, a08, a10, a12, r01.

## Checked again before the plan was written

| Claim | Note | Result | How |
|---|---|---|---|
| Phone grip of the left hand is not mirrored | a02 P01 | true: thumb x = +0.42 in both `phone/l` and `phone/r`, while `bar_upright` is mirrored | `grip_book.tres:55-56`, `item_grip.gd:209` |
| Q narrows the whole view to 48 degrees | a02 P02 | true | `camera_feel.gd:70`, `phone_pose.gd:12` |
| Two flashlight models change places on F | a01 H01 | seen on the film strips | `tools/capture_hand_film.gd` |
| A guest's flashlight script is off on other machines | a01 H08 | the cause is true, the result was not reproduced | `player.gd:270-271`, `flashlight.gd:283-296` |
| No floor of chapters 1-2 names its surface | a04 L12, a09 S1 | true: only old levels and test rooms do | search for `surface` |
| `is_leading_through_corn()` always answers no | a09 S9 | true | `steppe_road.gd:72`, `farmstead.gd:170` |
| The farmer's "go away for a while" is empty | a08 C2-03 | true | `farmstead_farmer.gd:533` |
| The ring on the belt can be touched only while he is busy | a08 C2-01 | true (`is_loose` and behind him) | `belt_key.gd` |
| Map lamps cast no shadow | a06 G03 | true for chapters 1-2: `FlickeringLamp`, the only lamp with a shadow, stands in no level of theirs | search for `shadow_enabled` |
| Main shaders have no mipmaps | a06 G17 | true | `psx_lit.gdshader:25`, `psx_foliage.gdshader:14` |
| No brightness setting | a06 G01 | true | search |
| Five map marks for looks and landmarks are unused | a05, a07 | true | search |
| Mount, dismount, wardrobe clips are never played | a03, a04 | true: named only in the list of `human_rig.gd` | search |
| Arman's wave goodbye and talking hands are called only by a retired story | a05 P4, P5 | true for `walk_away()` and `talk_for()` | `n1_story.gd:729, 735` |
| No checkpoint between the cow on the road and the farm | r01 L6, r05 L03 | true: `cp1_5`, then `cp2_0` | search |
| Who rides at full speed is never touched in the field | a11 M1 | true, the file says so itself | `field_hunt.gd:7` |
| Chapter 3 follows after the farm | a12 L01 | true | `chapters.gd` |
| "Reset controls" loses the throw key | a10 H16 | true: `throw_item` is not in `project.godot` | `control_bindings.gd:107` |
| Solo has no real pause | a10 H17 | true: nothing sets `paused` | search |
| City cars have no sound | a09 S7 | true | `city_traffic.gd` |

## Tried in the engine

**Own angle of view for what is in the hand** (`a02`, section 5.2) works with our `psx_lit` shader in Godot 4.7.2, Forward+. A small scratch project with a copy of the shader:

| Case | Red box on the screen |
|---|---|
| no own angle | 6471 px |
| own angle = the camera's 75 degrees | 6471 px, the same rectangle |
| own angle 48 degrees | 15932 px, the world behind it unchanged |
| wall in front of the box, no depth scale | the box is cut, 5144 px |
| wall in front of the box, `Z_CLIP_SCALE = 0.7` | whole again, 6471 px |

Not tried: the mask that separates the arms from the body, lamps on the hand, the phone's sharp screen, weak hardware.

## Outside facts opened again

| Claim | Result |
|---|---|
| 100STYLE: CC BY 4.0, 100 styles, forward, backward, sidestep, walking and running, 60 fps | true (author's page, Zenodo) |
| Quaternius libraries 1 and 2: CC0 | true |
| What is in the free part of library 1 | not written anywhere; to be seen only after the download |
| Free part of library 2 | 42 clips, among them carry, knockback, throw, lying face up; **no** jog, sprint, crawl, get up |
| Phasmophobia, 2026: animations added (5 May), swapping animation removed (11 May), hand animations for grabbing, dropping and doors removed "to speed up gameplay" (21 July), flashlight in the left hand | true (developer's patch notes) |
| Numbers of the Steam page of Scratch Creek | not opened again |

## Not checked by a second reader

a02, a04, a05, a06, a09, a11 and r02-r12, except for the rows above. All times of the chapters are computed, not measured. No sound was heard.
Line numbers and causes must be read again before each repair; a bug is reproduced first, then repaired.
