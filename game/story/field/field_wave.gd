class_name FieldWave
extends RefCounted
## One rush of the cow at the riders in the field, as the host has drawn it (`FieldWaveDraw`).

## FLANK: bursts out of the corn on one side and crosses the track before them. FEINT: noise on one side, she comes out of
## the other. CHARGE: straight at them along the track. RUN: beside them, then across. STRAGGLER is not drawn: she comes
## from behind for one who dawdles, stops or turns back.
enum Kind { FLANK, FEINT, CHARGE, RUN, STRAGGLER }

var kind: Kind = Kind.FLANK
## The side she comes from: 1 right, -1 left.
var side: float = 1.0
## Silence before it (s).
var pause: float = 6.0
## How far from the track she sets out (m), and how fast she is (m/s).
var distance: float = 14.0
var speed: float = 14.0
## How much of the way along the track she crosses it at (radians, positive: with the riders).
var angle: float = 0.0
## Her weaving: how far to either side of her line (m), how often (rad/s) and where in it she begins.
var weave: float = 1.5
var weave_rate: float = 3.0
var phase: float = 0.0
## From the roar until she sets out (s).
var warning: float = 1.1
## RUN: how long she runs beside them (s).
var beside: float = 3.0
## What she leaves between herself and a rider at full speed (m).
var room: float = 3.4


func swing(time: float) -> float:
	return weave * sin(phase + weave_rate * time)
