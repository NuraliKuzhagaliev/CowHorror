class_name UndergroundRules
extends RefCounted
## The pure rules of the part under the farm (docs/story/SCRIPT_2026-12-22.md, chapter 2): when the ways are open, how
## the farmer takes everybody, when the key can be pulled from his belt. No nodes: tests read these.

## What the farm looks like: the ways shut; the garage dark and everybody being taken; the ways open.
enum Stage { SHUT, TAKING, OPEN }
## Where the farmer's ring of keys is, as far as this part of the story is concerned.
enum KeyAt { NOWHERE, BELT, DEN, TAKEN }

## The light of the garage is gone for so long before he comes.
const DARK_BEFORE: float = 2.5
## He hunts one player for so long; whom he cannot get to he has all the same (they wake up in the cage).
const QUARRY_LIMIT: float = 25.0
const NO_WAY_LIMIT: float = 3.0
## Less than this in half a second is standing still (metres).
const STANDS_STILL: float = 0.15
const TAKING_LIMIT: float = 150.0
## Faster than anybody runs (sprint: 5.2 m/s).
const TAKING_SPEED: float = 7.5
const TAKES_WITHIN: float = 1.9
const TAKES_NEAR: float = 1.25
## The one he cannot get to screams, sleeps, and lies in the cage so much later.
const SNATCH_SECONDS: float = 1.0
## The taking is the story: it frightens up to here and no heart gives out over it. They wake up calmer than that.
const TAKING_STRESS: float = 85.0
const WAKING_STRESS: float = 35.0
## He comes out of the dark no nearer and no further than this.
const COMES_FROM: Vector2 = Vector2(11.0, 32.0)

const GRATE_SECONDS: float = 5.0
const GRATE_NOISE: float = 12.0

## Creeping on all fours, unaware and hunting; a crouched player makes 1.4 m/s.
const CRAWL_SPEED: float = 2.2
const CRAWL_HUNT_SPEED: float = 2.7
const CRAWL_DRAG_SPEED: float = 3.4
## Lower than this he goes down on all fours, and gets up again only with this much room over him.
const CRAWLS_UNDER: float = 1.8
const STANDS_FROM: float = 2.0
## Under this height (y) the ground is over his head.
const BELOW: float = -0.6
## His own length ahead of a crawl he goes down.
const CRAWL_MARGIN: float = 0.9

## He looks at a cage so often, for so long; not at one that is too near a player he has not seen.
const CHECK_EVERY: float = 45.0
const CHECK_SECONDS: float = 7.0
const CHECK_NOT_WITHIN: float = 8.0
## Nobody has pulled the key from his belt for so long: he leaves it in his den.
const LEAVES_KEY_AFTER: float = 150.0
## An arm's reach to the ring at his back, and how far round behind him one has to be (the cosine).
const KEY_REACH: float = 1.8
## So long one works at the ring (seconds). On all fours he is quicker than whoever creeps after him: it is off sooner, and
## a little further off.
const KEY_SECONDS: float = 1.2
const KEY_SECONDS_CRAWLING: float = 0.6
const KEY_REACH_CRAWLING: float = 2.1
const KEY_BEHIND: float = 0.35


## The stage for a phase of the story (`FarmsteadStory.Phase`).
static func stage_for(phase: int) -> Stage:
	if phase < FarmsteadStory.Phase.CAPTURE:
		return Stage.SHUT
	return Stage.TAKING if phase == FarmsteadStory.Phase.CAPTURE else Stage.OPEN


## Whom he takes first: the nearest to the truck. Peer -> distance; ties by the smaller number.
static func order(gaps: Dictionary[int, float]) -> Array[int]:
	var peers: Array[int] = gaps.keys()
	peers.sort_custom(func(a: int, b: int) -> bool: return gaps[a] < gaps[b] if gaps[a] != gaps[b] else a < b)
	return peers


## He gives up running after this one and has them anyway.
static func must_snatch(hunted_for: float, no_way_for: float, taking_for: float) -> bool:
	return hunted_for >= QUARRY_LIMIT or no_way_for >= NO_WAY_LIMIT or taking_for >= TAKING_LIMIT


## Whether `at` is behind somebody who stands at `his` place (-Z forward), near enough to reach his belt.
static func is_behind(his: Transform3D, at: Vector3, reach: float = KEY_REACH) -> bool:
	var to: Vector3 = at - his.origin
	if absf(to.y) > 1.6:
		return false
	to.y = 0.0
	if to.length() > reach or to.length() < 0.01:
		return false
	return to.normalized().dot((his.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()) >= KEY_BEHIND


## Whether he goes on all fours: `clearance` is the lowest thing over him and just ahead.
static func crawls(clearance: float, crawls_now: bool, has_crawls: bool) -> bool:
	return has_crawls and clearance < (STANDS_FROM if crawls_now else CRAWLS_UNDER)


## The pace of a crawl by what he does there.
static func crawl_pace(hunting: bool, drags: bool) -> float:
	if drags:
		return CRAWL_DRAG_SPEED
	return CRAWL_HUNT_SPEED if hunting else CRAWL_SPEED


## An empty of the artist's as the box it stands for: its scale is half of the size.
static func box_of(zone: Node3D) -> AABB:
	var half: Vector3 = zone.scale.abs()
	return AABB(zone.position - half, half * 2.0)
