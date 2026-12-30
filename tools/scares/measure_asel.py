"""Numbers of Asel's clips: how far a standing hand or foot slides, how low anything goes. python tools/scares/measure_asel.py"""

import numpy as np

import asel_clips as ac
import bodykit as bk
import glbkit as gk
from posekit import Rig

rig = Rig(gk.build_hands.Glb(gk.MODELS + "/characters/asel/char_asel.glb"))
for name, (seconds, make, _loops) in ac.CLIPS.items():
    pose_at = make(rig)
    poses = [(t, pose_at(t)) for t in np.linspace(0, seconds, round(seconds * 30) + 1)]
    lowest = min((p.at(b)[1], b, round(t, 2)) for t, p in poses for b in rig.order if not b.startswith(("hair", "root")))
    line = "%-16s %.2f s, lowest joint %.3f (%s at %.2f), head at the end %s" % (name, seconds, *lowest, poses[-1][1].at("head").round(2))
    if name in ac.METRES:
        pace, worst = ac.METRES[name] / seconds, 0.0
        for bone, up in (("hand.L", 0.036), ("hand.R", 0.036), ("toe.L", 0.045), ("toe.R", 0.045)):
            stood = None
            for t, p in poses:
                at = p.at(bone) + (0, 0, pace * t)
                if p.at(bone)[1] < min(q.at(bone)[1] for _, q in poses) + 0.002:
                    stood = at if stood is None or np.linalg.norm(at - stood) > 0.3 else stood
                    worst = max(worst, np.linalg.norm(at - stood))
                else:
                    stood = None
        line += ", %.2f m a cycle (%.2f m/s), slides at most %.1f cm" % (ac.METRES[name], pace, worst * 100)
    print(line)
