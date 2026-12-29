"""Yotland's star as numbers: six arms (the lambdas of the NixOS snowflake), each turned a quarter on its own centre. y down."""
import math

ARM = [(-97.708, 5.535), (24.489, 217.21), (-31.668, 217.737), (-64.292, 160.868), (-97.148, 217.433), (-125.05, 217.422), (-139.341, 192.732), (-92.531, 112.242), (-125.76, 54.416)]
SMALL = [(-99., 7.2), (13.9, 202.8), (-40.2, 202.8), (-65.5, 158.9), (-90.8, 202.8), (-132.2, 202.8), (-138.6, 191.8), (-92.5, 112.1), (-126., 54.1)]  # wider cuts, for small sizes (as qml/Knot.qml)
OWN = (-50.112, 111.787)      # an arm's own centre
TALL = 215.1                  # half the star's height


def apart(turn):
    """how far out an arm must stand at this turn, or it runs into the next one"""
    return .82 * math.sin(math.pi * turn ** .777) ** 3.6 if 0 < turn < 1 else 0.


def arms(cx, cy, r, turn=1., rot=0., far=0., arm=ARM):
    """six outlines round cx, cy; r = half height; turn 0 = snowflake, 1 = star; far = how far out, 1 = as far again"""
    k, ca, sa = r / TALL, math.cos(-math.pi / 2 * turn), math.sin(-math.pi / 2 * turn)
    own = [((x - OWN[0]) * ca - (y - OWN[1]) * sa + OWN[0] * (1 + far), (x - OWN[0]) * sa + (y - OWN[1]) * ca + OWN[1] * (1 + far)) for x, y in arm]
    for i in range(6):
        c, s = math.cos(i * math.pi / 3 + rot) * k, math.sin(i * math.pi / 3 + rot) * k
        yield [(cx + x * c - y * s, cy + x * s + y * c) for x, y in own]
