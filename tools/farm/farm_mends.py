"""What is mended by hand in the artist's farm (mend_farm.py does it, docs/FARM_MENDS.md tells it in words), in the order in which it is done:
(what is done, mesh, material, box of the middle, ...). At the end the many small things that settle.py found."""

import farm_finds

FURNITURE = "farm_house_furniture-col"
PROPS = "farm_house_props"
PROPS_25 = "farm_house25_props"
RUST = "mat_metal_pipe_rust"
PAINTED = "mat_fh_wood_painted"
COUNTER = "mat_counter_wood"
IRON = "mat_fh_iron.001"

# So far the fridge goes away from the sink: its door opens before the worktop and no more through it.
FRIDGE_GOES = (0.0, 0.0, 0.37)

KITCHEN = [
    # An older fridge door and the door of a cupboard that is no more stood in the way of those that open.
    ("drop", FURNITURE, "mat_fh_enamel", (65.0, 1.2, -46.8, 65.2, 1.6, -46.4)),
    ("drop", PROPS, PAINTED, (64.2, 0.9, -47.1, 64.4, 1.2, -46.8)),
    ("shift_node", "openable_house_fridge-col", FRIDGE_GOES),
    ("shift_node", "open_door_house_fridge_a_n110-col", FRIDGE_GOES),
    ("shift_node", "loot_house_fridge_01", FRIDGE_GOES),
    ("shift_node", "loot_house_fridge_02", FRIDGE_GOES),
    ("shift_node", "loot_house_fridge_03", FRIDGE_GOES),
    # The worktop goes on to the wall behind the fridge, and the corner under it is boarded up.
    ("stretch", FURNITURE, "mat_counter_wood", (64.5, 1.42, -47.7, 64.8, 1.46, -47.4), (None, None, None), (65.9, None, None)),
    ("box", "openable_house_sink_r-col", PAINTED, (64.9, 0.6, -47.33), (65.9, 1.42, -47.31)),
    # The sink stands on two legs and has a drain; the tap comes out of a plate on the wall.
    ("rod", PROPS, RUST, (63.75, 0.6, -47.3), (63.75, 1.44, -47.3), 0.016),
    ("rod", PROPS, RUST, (64.25, 0.6, -47.3), (64.25, 1.44, -47.3), 0.016),
    ("rod", PROPS, RUST, (64.0, 1.29, -47.53), (64.0, 0.92, -47.53), 0.028),
    ("rod", PROPS, RUST, (64.0, 0.94, -47.52), (64.0, 0.94, -47.86), 0.028),
    ("box", PROPS, RUST, (63.9, 1.59, -47.855), (64.05, 1.72, -47.826)),
    # The bucket stood where a door of the cupboard swings.
    ("move", PROPS, RUST, (62.4, 0.7, -47.1, 62.8, 1.0, -46.8), (-0.74, 0.0, 0.0), 3),
]

HOUSE = [
    # The pipes of the washroom went through the bath, the boiler and the chair: now they run along the wall behind them.
    ("move", PROPS, RUST, (68.0, 0.74, -32.21, 70.0, 0.76, -32.19), (0.0, 0.0, 0.027)),
    ("move", PROPS, RUST, (68.0, 0.84, -32.26, 70.0, 0.86, -32.24), (0.0, 0.0, 0.077)),
    ("move", PROPS, RUST, (68.0, 0.94, -32.31, 70.0, 0.96, -32.29), (0.0, 0.0, 0.127)),
    ("move", PROPS, RUST, (69.95, 1.6, -32.25, 70.05, 1.8, -32.23), (0.0, 0.0, 0.065)),
    ("stretch", PROPS, RUST, (69.95, 0.95, -32.45, 70.05, 1.1, -32.35), (None, None, None), (None, None, -32.17)),
    # The boards under the stairs went into the sofa.
    ("stretch", "farm_house-col", "mat_wood_planks", (55.8, 2.0, -33.9, 56.0, 2.2, -33.7), (None, None, None), (58.12, None, None)),
    # Doors of the wardrobes from before they could be opened: each had two, one of them in its way.
    ("drop", "farm_house_ext_props", COUNTER, (50.7, 1.5, -54.0, 51.0, 1.8, -53.7)),
    ("drop", PROPS, COUNTER, (53.1, 4.5, -36.2, 53.4, 4.8, -35.9)),
    # The hall: knobs that stayed in the air when a drawer came out, and a drawer that lay before the lowest one, half in the boards.
    ("drop", PROPS, RUST, (52.77, 1.0, -35.95, 52.82, 1.5, -35.85), 2),
    ("move", PROPS, COUNTER, (53.0, 0.6, -35.8, 53.3, 0.8, -35.4), (0.43, 0.05, 0.0)),
    # The doors under the long bench were higher than the room under its top.
    ("stretch", "open_door_house_bench_a_n110-col", "mat_wood_planks", (70.0, 0.5, -52.0, 72.0, 2.0, -50.0), (None, None, None), (None, 1.43, None)),
    ("stretch", "open_door_house_bench_b_p110-col", "mat_wood_planks", (70.0, 0.5, -52.0, 72.0, 2.0, -50.0), (None, None, None), (None, 1.43, None)),
    # The workbench of the hangar is a solid block: its end stood round the steel drawers.
    ("stretch", "farm_hangar_machinery-col", "mat_wood_planks", (102.4, 0.4, -6.7, 102.6, 0.5, -6.5), (101.76, None, None), (None, None, None)),
    # The desk of the wife: the cloth over the machine hung before the drawer, and the back of the chair stood in its way.
    ("stretch", PROPS_25, "mat_fh_fabric", (68.5, 3.9, -32.8, 68.7, 4.2, -32.5), (None, 4.322, None), (None, None, None)),
    ("move", FURNITURE, COUNTER, (67.93, 3.6, -33.8, 68.38, 4.6, -33.32), (0.0, 0.0, -0.1), None),
    # Her diary in the wardrobe stood out through its shut door.
    ("shift_node", "paper_diary_book", (0.0, 0.0, 0.13)),
    # The table under the window went through the curtains.
    ("stretch", PROPS_25, "mat_fh_fabric", (71.6, 4.8, -45.2, 71.8, 5.0, -44.8), (None, 4.43, None), (None, None, None)),
    ("stretch", PROPS_25, "mat_fh_fabric", (71.6, 4.8, -46.0, 71.8, 5.1, -45.8), (None, 4.43, None), (None, None, None)),
    # The door of the old fridge lay with its half under the fridge.
    ("move", "farm_house_ext_props", "mat_fh_enamel", (50.9, 0.6, -46.1, 51.2, 0.8, -45.9), (0.0, 0.0, 0.44)),
]

YARD = [
    # The links of the chain in the hangar did not reach one another.
    ("rod", "farm_hangar_props", RUST, (112.0, 2.6, -14.0), (112.0, 6.62, -14.0), 0.012),
]

# Two family pictures hung in the air, three metres before the wall of the landing.
_PHOTO_A, _PHOTO_B = (53.7, 5.0, -38.45, 54.3, 5.45, -38.40), (54.6, 5.1, -38.45, 55.0, 5.45, -38.40)
HOUSE += [
    ("move", "farm_house25_props", "mat_counter_wood", _PHOTO_A, (0.0, 0.0, -2.984)),
    ("move", "farm_house25_props", "mat_farm_photo_02", _PHOTO_A, (0.0, 0.0, -2.984)),
    ("move", "farm_house25_props", "mat_counter_wood", _PHOTO_B, (-1.65, 0.0, -2.984)),
    ("move", "farm_house25_props", "mat_farm_photo_09", _PHOTO_B, (-1.65, 0.0, -2.984)),
    ("move", "farm_house25_props", "mat_fh_glass_broken", _PHOTO_B, (-1.65, 0.0, -2.984), 2),
]

# One saw the sky round the doors: 5 cm at each side, 10 above.
HOLES = [
    *[("leaf", f"farm_house_door_{which}-col", PAINTED, 0.047, 0.094, 0.046) for which in ("main", "bedroom", "ruined", "north", "west")],
    ("leaf", "farm_garage_back_door-col", "mat_wood_planks", 0.046, 0.024, 0.0),
    ("leaf", "farm_basement_door-col", "mat_fh_steel", 0.044, 0.014, 0.046),
    ("leaf", "farm_shelter_door-col", RUST, 0.0, 0.014, 0.046),
    # Between the walls of the garage and its sloping roof there was a wedge of daylight on three sides.
    ("box", "farm_garage-col", "mat_brick_silicate", (98.908, 2.95, -73.42), (99.092, 3.32, -66.62), None, ((99.0, 3.2, -70.0), (1, 0, 0), 1.86)),
    ("box", "farm_garage-col", "mat_brick_silicate", (88.908, 2.95, -73.42), (89.092, 3.32, -66.62), None, ((89.0, 3.2, -70.0), (1, 0, 0), 1.86)),
    ("box", "farm_garage-col", "mat_brick_silicate", (88.92, 3.0, -73.59), (99.08, 3.432, -73.41)),
    # Over the covered way from the house to the cowshed.
    ("box", "farm_house_window_frames", "mat_wood_planks", (46.86, 2.79, -38.0), (46.945, 2.87, -36.2)),
    # The silo had no roof when one stood in it.
    ("backs", "farm_north-col", "mat_fh_steel", (111.9, 14.0, -92.1, 112.1, 14.8, -91.9)),
    # The gables of the barn with the cages had no inside: the whole triangle under the roof was sky. So had those of the house, which are seen from
    # the ruined room through its broken ceiling.
    ("backs", "farm_barn-col", "mat_wood_planks", (8.9, 4.2, -68.2, 9.1, 4.4, -67.8)),
    ("backs", "farm_barn-col", "mat_wood_planks", (22.9, 4.2, -68.2, 23.1, 4.4, -67.8)),
    ("face_backs", "farm_house-col", "mat_fh_plaster_ext.001", (46.8, 8.7, -45.1, 46.9, 8.8, -44.9)),
    ("face_backs", "farm_house-col", "mat_fh_plaster_ext.001", (72.1, 8.7, -45.1, 72.2, 8.8, -44.9)),
    # Hairlines between the plates of the walls beside the stairs of the shelter.
    ("box", "farm_underground_props", "mat_bridge_old_concrete", (79.004, -3.0, -78.1), (79.05, -0.05, -71.1)),
    ("box", "farm_underground_props", "mat_bridge_old_concrete", (76.95, -3.0, -78.1), (76.996, -0.05, -72.15)),
]

# Two skins in one plane flicker.
FLICKER = [
    ("grow", "farm_north-col", "mat_fh_iron.001", (111.5, 0.5, -92.5, 112.5, 12.8, -91.5), 1.004),
    ("move", "farm_hangar_shell-col", "mat_hangar_corrugated_holes", (99.9, 7.0, -19.0, 100.1, 8.7, -17.0), (0.015, 0.0, 0.0)),
    ("move", "farm_combine-col", RUST, (36.0, 3.1, -91.5, 37.0, 3.2, -90.5), (0.0, 0.026, 0.0)),
]

LEFTOVERS = [
    # The washing line under the roof ended before the walls.
    ("rod", PROPS_25, "mat_sacking", (52.06, 5.73, -56.38), (61.94, 5.73, -56.38), 0.006, 5),
    # Roots in the den, off its ceiling.
    ("move", "farm_underground_props", "mat_ug_earth", (26.6, -2.1, -58.5, 27.4, -0.8, -57.8), (0.0, 0.1, 0.0), None),
    # Food and a plate over the stove's table.
    ("move", PROPS, "mat_fh_meat", (58.4, 1.1, -47.7, 58.65, 1.25, -47.4), (0.0, -0.029, 0.0), None),
    ("move", PROPS, "mat_fh_glass_dirty", (58.6, 1.1, -47.7, 58.8, 1.3, -47.5), (0.0, -0.049, 0.0), None),
]

# What stands in the yard as big as a man's knee and more, and was walked through: the kennel, the trough, the heap, the cart, the trestle, the grindstone.
SOLID = [("solids", "farm_cowshed_carcasses-colonly", "farm_yard_solids-colonly", [
    (84.95, 0.0, -60.35, 86.4, 1.1, -58.9), (37.1, 0.0, -62.85, 38.9, 0.6, -61.15), (102.5, 0.0, -92.0, 104.5, 0.75, -90.05),
    (104.25, 0.0, -64.15, 105.75, 0.6, -62.65), (82.75, 0.0, -62.35, 83.7, 1.0, -60.9), (24.75, 0.0, -72.55, 25.25, 1.1, -71.45),
])]

# The earth of the yard came up through the floors of the garage (over half of it), the cowshed, the barn and the hangar.
_FLOORS = [((89.0, -73.5, 99.0, -66.5), 0.03), ((32.0, -38.0, 44.0, -4.0), 0.02), ((9.0, -72.5, 23.0, -63.5), 0.02), ((94.0, -30.2, 134.2, -5.8), 0.03)]
_EARTH = {"env_farm_ground-col": 0.0, "env_farm_blend_soil": 0.006, "env_farm_blend_mud": 0.008, "env_farm_blend_gravel": 0.014, "env_farm_blend_grass": 0.02}
GROUND = [("sink", name, box, floor, over) for box, floor in _FLOORS for name, over in _EARTH.items()]

SETTLED = [("settle", "tools/farm/settled.json")]

# Under each of his lids lay a second one, a board across the whole chest: the owner opened one and saw another lid (2026-01-01).
_CHEST = ("openable_house_trunk-col", COUNTER)
_CRATE = ("openable_barn_box-col", "mat_wood_planks")
_ENAMEL = ("openable_house_fridge-col", "mat_fh_enamel")
INSIDES = [
    ("mouth", *_CHEST), ("mouth", "openable_house_far_trunk-col", COUNTER), ("mouth", "openable_house_attic_trunk-col", COUNTER),
    ("mouth", "openable_house_freezer-col", "mat_fh_enamel"), ("mouth", *_CRATE),
    # Solid blocks that looked as if they opened: a chest in the ruined room and one in the north-west room, two crates, the gas stove.
    ("drop", FURNITURE, COUNTER, (52.6, 3.85, -46.7, 52.7, 3.95, -46.6)),
    # Under the rug one hides beneath stays a solid one; the chest that opens is the half beside it.
    ("box", FURNITURE, COUNTER, (52.2, 3.6, -47.8), (53.1, 4.2, -46.62)),
    ("chest", "house_ruin_trunk", COUNTER, (53.1, 3.6, -45.5), 90, (1.1, 0.62, 0.9), _CHEST),
    ("mark_at", "loot_house_ruin_trunk_01", ((52.45, 3.64, -45.75), 90)),
    ("drop", "farm_house_ext-col", COUNTER, (47.5, 3.8, -39.2, 47.6, 3.95, -39.1)),
    ("drop", "farm_house_ext_props", RUST, (47.5, 4.15, -39.2, 47.6, 4.2, -39.1)),
    ("chest", "house_nw_box", COUNTER, (47.9, 3.6, -38.7), 90, (0.9, 0.6, 0.7), _CHEST, RUST),
    ("drop", "farm_house_ext-col", "mat_wood_planks", (49.3, 4.25, -32.7, 49.45, 4.35, -32.6)),
    ("chest", "house_west_crate", "mat_wood_planks", (49.7, 4.1, -32.95), 180, (0.65, 0.4, 0.6), _CRATE),
    ("drop", "farm_house_ext-col", "mat_wood_planks", (51.1, 4.3, -57.4, 51.3, 4.4, -57.3)),
    ("chest", "house_attic_crate", "mat_wood_planks", (50.8, 4.15, -57.0), 0, (0.8, 0.4, 0.7), _CRATE),
    ("drop", FURNITURE, "mat_fh_enamel", (61.25, 1.0, -47.6, 61.35, 1.05, -47.5)),
    ("drop", PROPS, "mat_fh_enamel", (61.25, 0.75, -47.5, 61.35, 0.85, -47.4)),
    ("cooker", "house_cooker", "mat_fh_enamel", (61.0, 0.6, -47.25), 0, (0.6, 0.85, 0.6), _ENAMEL),
    # The old fridge had lost its door, and behind it was a wall.
    ("drop", "farm_house_ext-col", "mat_fh_enamel", (51.2, 1.3, -46.7, 51.3, 1.4, -46.5)),
    ("husk", "farm_house_old_fridge", "mat_fh_enamel", (50.93, 0.6, -45.983), 2.86, (0.7, 1.5, 1.2), _ENAMEL, (0.48, 0.86)),
    # On the landing hangs a cupboard no hand opens (Openables.LOCKED): one evening it stands open (Poltergeist).
    ("wall_box", "house_wall_box", PAINTED, (52.312, 4.7, -38.12), 90, (0.54, 0.62, 0.16), ("openable_house_sink_l-col", PAINTED)),
    ("mark_at", "loot_house_freezer_03", ((68.62, 0.74, -57.4), 0)),
    ("dark_inside",),
    # The two that are as deep as a hip is high: old hay in one, ice in the other.
    ("fill", "barn_box", "hay", (1.7, 0.73), 0.4, 0.5), ("fill", "house_freezer", farm_finds.WHITE, (1.9, 0.75), 0.46, (0.52, 0.6, 0.66)),
    *[("shift_node", f"loot_barn_box_0{i}", (0.0, 0.34, 0.0)) for i in (1, 2)], *[("shift_node", f"loot_house_freezer_0{i}", (0.0, 0.32, 0.0)) for i in (1, 2, 3)],
]

# What lies in them (farm_finds.py), in the space of the piece: from its front left corner, or from the middle of a drawer's front.
FINDS = [("find_in", *find) for find in (
    ("barn_box", "boots", (1.0, 0.395, -0.4)), ("cowshed_bench_a2", "chalk", (0.14, 0.03, -0.2)), ("garage_bench", "bells", (0.32, 0.42, -0.22)),
    ("garage_lockers", "satchel", (0.42, 0.1, -0.27)), ("hangar_bench_a2", "phones", (0.0, 0.03, -0.22)), ("hangar_lockers", "plates", (0.62, 0.1, -0.41)),
    ("slaughter_locker", "apron", (0.34, 0.1, -0.24)),
    ("house_bench", "jars", (0.5, 0.44, -0.27)), ("house_buffet", "cups", (0.45, 0.47, -0.26), 12), ("house_hall_a2", "hat", (-0.28, 0.03, -0.22), 18),
    ("house_hall_a3", "keys", (0.24, 0.03, -0.2)), ("house_sideboard", "milk", (0.55, 0.08, -0.24)), ("house_sink_l", "poison", (0.34, 0.44, -0.22)),
    ("house_sink_m_a2", "knives", (0.0, 0.03, -0.2)), ("house_sink_r", "bucket", (0.3, 0.08, -0.3)), ("house_trunk", "halter", (1.0, 0.046, -0.24), 196),
    ("house_cooker", "roast", (0.3, 0.38, -0.3)), ("house_freezer", "parcels", (1.1, 0.452, -0.38)),
    ("house_altar_a2", "candles", (0.0, 0.03, -0.18)), ("house_altar_a3", "braid", (-0.14, 0.03, -0.2), 70), ("house_altar_b3", "teeth", (0.16, 0.03, -0.18)),
    ("house_attic_trunk", "clothes", (1.5, 0.04, -0.38)), ("house_desk_a", "buttons", (0.0, 0.029, -0.2)), ("house_far_trunk", "veil", (0.55, 0.046, -0.33)),
    ("house_kid_wardrobe", "doll", (0.46, 0.37, -0.36)), ("house_nightstand_a1", "pills", (-0.1, 0.03, -0.16)), ("house_vanity_r_a3", "brush", (-0.02, 0.03, -0.16)),
    ("house_ruin_trunk", "papers", (0.56, 0.034, -0.4)), ("house_nw_box", "watches", (0.44, 0.034, -0.32)), ("house_west_crate", "films", (0.32, 0.034, -0.3)),
    ("house_wall_box", "drawing", (0.27, 0.32, -0.148)), ("house_attic_crate", "baubles", (0.4, 0.034, -0.35)),
)]
MENDS = KITCHEN + HOUSE + YARD + HOLES + FLICKER + GROUND + LEFTOVERS + SOLID + SETTLED + INSIDES + FINDS
# The file of the gore. The carcass in the barn hung on nothing, and its bones were not joined.
_SPINE = [(18.6, 3.42), (19.14, 3.17), (19.24, 2.71), (19.31, 2.0), (19.34, 1.5), (19.3, 1.32), (19.1, 1.2), (19.0, 1.13)]
GORE = [
    *[("rod", "farm_gore", "mat_fh_bone", (*a, -67.6), (*b, -67.6), 0.018, 5) for a, b in zip(_SPINE, _SPINE[1:])],
    ("rod", "farm_gore", "mat_fh_bone", (18.73, 2.44, -67.6), (18.82, 2.3, -67.4), 0.014, 5),
    ("rod", "farm_gore", RUST, (19.14, 3.0, -67.48), (19.0, 5.1, -67.6), 0.012, 5),
    ("rod", "farm_gore", RUST, (19.14, 3.0, -67.73), (19.0, 5.1, -67.6), 0.012, 5),
    # A side of meat in the slaughterhouse that hung on nothing.
    ("rod", "farm_gore", RUST, (86.78, 2.2, -92.56), (86.78, 3.88, -92.56), 0.012, 5),
    # Scraps in the basement at the height of a table that is not there: on the floor, in their blood.
    *[("move", "farm_gore", material, box, (0.0, down, 0.0), None) for material in ("mat_fh_meat", "mat_fh_bone") for box, down in (
        ((81.2, -2.2, -95.2, 81.6, -1.9, -94.8), -0.87), ((80.5, -2.15, -95.0, 80.95, -1.9, -94.6), -0.966), ((85.7, -2.2, -95.9, 86.15, -1.9, -95.45), -0.87))],
    *SETTLED,
    # Three skulls hung before windows, on nothing: they lie on their boards.
    *[("move", "farm_gore", material, box, (0.0, -0.152, 0.0), count)
      for box in ((71.2, 5.1, -50.9, 72.05, 5.55, -50.3), (69.3, 5.1, -58.0, 69.9, 5.55, -57.3), (64.6, 5.1, -58.0, 65.2, 5.55, -57.3))
      for material, count in (("mat_fh_bone", 16), ("mat_fh_iron.001", 4))],
]
