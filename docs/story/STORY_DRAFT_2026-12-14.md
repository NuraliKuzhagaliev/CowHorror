# Story outline from the developer (2026-12-14) - DRAFT, "approximately like this"

Written down as given. It is an approximate outline of how the finished demo should play. Where it differs
from `docs/GDD.md` and the five built chapters (`docs/CHAPTERS_SPEC.md`), the difference is listed in
`docs/story/STORY_DIFF.md` and waits for the developer's decision.

## Chapter 1 - Start
- A group of friends cycles out of town to a place with rumours of strange events. They want to film it as proof.
  One more friend (NPC) goes with them and carries the video camera.
- **Abandoned petrol station.** The NPC needs the toilet; the group stops at an empty station with a small shop.
  Players may enter and search the shop. The NPC runs out of the toilet scared: he saw something strange inside.
  The players check the toilet together: nothing unusual. The NPC then goes behind a tree.
- **The NPC disappears.** A loud scream. At the tree: bloody clothes and the NPC's camera; the friend is gone.
  The players pick up the camera and watch the last recording.
- **Last recording.** The NPC jokingly films himself behind the tree; an unknown creature attacks and drags him away off-frame.
- **First bloody cow.** A strange sound; they turn and see a cow, at first nothing seems wrong with it. It starts chasing
  them; they must get on the bikes and escape.
- **Cornfield escape.** During the chase they turn off the road into a tall cornfield, keep going through the corn,
  and finally reach the territory of an old farm. End of chapter 1.

## Chapter 2 - The farm
- Arrival: they shook off the cow for a while; the farm looks abandoned and frightening, strange and creepy finds; they are not alone.
- **The mad farmer** appears and hunts them: explore, hide, run, study the buildings, look for a way out. They find an old,
  broken car.
- **Repairing the car** is a full game task (search the farm for parts, do the repair steps, co-op) while the farmer hunts them.
- **The cow kills the farmer.** As they drive off the cow appears and attacks the farmer; the players see it kill him; then the cow chases
  their car.
- **Car chase.** In the car they find a shotgun; they shoot the cow to stun it and gain distance. First off-road, then onto a normal road.
  The car runs out of petrol. They stop and see a strange, creepy village nearby. End of chapter 2.

## Chapter 3 - The village
- The cow has already reached the village and keeps hunting them. Goal: find petrol. Search houses, yards, outbuildings, find canisters,
  hide from the cow, watch noise. Players may split up (faster, riskier). Return to the car, refuel, continue.
- **Police post** by the forest: they stop and ask for help, tell what happened and show their video recordings as evidence.
- **Reaction depends on the quality and amount of video evidence** (believe / sceptical); later events are the same either way.
- **Attack at the post.** The police walk them out to the patrol car; both the players' and the police cars are badly damaged;
  the cow attacks and kills the police; while it is busy the players run into the forest. End of chapter 3.

## Chapter 4 - The forest
- **Ranger tower.** Not abandoned: computers and radios work, hot coffee, food, clean. A camera suddenly turns to the door: a black
  silhouette; it is only the tower worker who stepped out to the toilet. He does not believe their story but is friendly and offers the radio.
- **Power cut.** Everything shuts down; he says it happens often and goes to the fuse panel, asking them to stay. He does not come back.
- **Fuse panels.** To restore power several panels must be switched on at the same time. The players split up and coordinate by the walkie-talkies
  found in the tower: find all panels, establish contact, agree on the moment, switch them together, return. One player finds a dead ranger by a panel.
- **Hunt in the forest.** The cow hunts them while they are apart: each finds panels alone, watches the surroundings, avoids the monster,
  finds hiding places, keeps the radio contact.
- **Power restored** when all panels are switched on together; light returns on and around the tower.
- **Permanent death in this chapter:** a dead player does not respawn; the others go on; if all die, bad ending.
- **Last call for help.** Back at the tower the survivors can radio the military; they must send the collected video evidence; enough
  evidence convinces the military, otherwise they must collect more footage.
- **Safe zone.** The cow cannot approach the tower because it fears the bright light around it. While power works, the tower is a temporary
  refuge. This ends the current story sequence.

## Also asked in the same message
- Make a basic map sketch (graybox) so the whole story can be played from start to end once.
- Think through all mechanics and all interactions with items and vehicles.
- Bike acceleration must take a bit longer (done: 14 m/s in about 4.4 s, `Vehicle.BIKE_ACCELERATION`).
- Hands on the handlebars, pedalling legs and similar details (done in `game/player/pose`).
- Final result should look like a ready demo with fully thought-out mechanics. Left for later: 3D models (characters, items, map) and playtests.
