"""Where Puff's faces are in the approved sheets, measured by eye on gridded crops (sheet px, so a re-cut never moves them).

Eye: (cx, cy, rx, ry) of the eyeball, back eye first. brows: extra ellipses (cx, cy, rx, ry) cut with that eye.
Mouth: anchor (the middle of the upper lip, which lines up between faces) and region ellipses; exclude: ellipses kept out.
flip: "h" for a left-facing drawing, "v" for faint (belly up, face on the right), so every face reads right-facing and upright.
"""

BODIES = {
    "small": {"default": "grin",
              "eyes": [(318, 481, 44, 46), (392, 460, 30, 48)], "brows": [[], [(352, 380, 30, 16)]],
              "mouth": (350, 540), "mouth_region": [(352, 572, 72, 46)]},
    "half": {"default": "determined",
             "eyes": [(803, 428, 58, 52), (905, 412, 46, 48)], "brows": [[(800, 380, 56, 24)], [(890, 372, 40, 22)]],
             "mouth": (855, 495), "mouth_region": [(858, 508, 68, 34)]},
    "full": {"default": "shocked",
             "eyes": [(1335, 360, 82, 62), (1475, 348, 68, 60)], "brows": [[(1300, 282, 40, 22)], [(1440, 272, 38, 20)]],
             "mouth": (1420, 435), "mouth_region": [(1421, 480, 32, 54)]},
    # The six puff-up drawings (art/approved/sprites/puff_puffup.png px; eyes measured from the eye whites, mouths
    # from the teeth or the open mouth), so the size drawings blended in game carry the same faces.
    "puffup_0": {"default": "grin",
                 "eyes": [(233, 335, 33, 30), (288, 324, 26, 29)], "brows": [[], []],
                 "mouth": (236, 393), "mouth_region": [(240, 404, 34, 22)]},
    "puffup_1": {"default": "grin",
                 "eyes": [(580, 324, 32, 31), (632, 314, 24, 30)], "brows": [[], []],
                 "mouth": (592, 385), "mouth_region": [(596, 396, 36, 22)]},
    "puffup_2": {"default": "determined",
                 "eyes": [(926, 314, 32, 32), (992, 308, 26, 30)],
                 "brows": [[(920, 276, 32, 14)], [(990, 262, 28, 18)]],
                 "mouth": (970, 369), "mouth_region": [(972, 377, 44, 22)]},
    "puffup_3": {"default": "determined",
                 "eyes": [(1265, 304, 35, 32), (1332, 294, 28, 30)],
                 "brows": [[(1258, 266, 34, 14)], [(1330, 254, 30, 18)]],
                 "mouth": (1314, 357), "mouth_region": [(1316, 366, 48, 24)]},
    "puffup_4": {"default": "shocked",
                 "eyes": [(1618, 300, 38, 38), (1688, 294, 32, 36)],
                 "brows": [[(1612, 248, 30, 12)], [(1690, 244, 26, 12)]],
                 "mouth": (1660, 362), "mouth_region": [(1660, 374, 20, 24)]},
    "puffup_5": {"default": "shocked",
                 "eyes": [(1980, 299, 38, 38), (2052, 292, 33, 32)],
                 "brows": [[(1974, 247, 30, 12)], [(2054, 244, 26, 12)]],
                 "mouth": (2022, 361), "mouth_region": [(2022, 373, 20, 24)]},
}

# Every approved face: the pose it is cut from, and which layers are usable (None = not usable, with the reason in SKIPPED).
FACES = {
    "grin": {"pose": "small", "eyes": BODIES["small"]["eyes"], "brows": BODIES["small"]["brows"],
             "mouth": BODIES["small"]["mouth"], "mouth_region": BODIES["small"]["mouth_region"]},
    "determined": {"pose": "half", "eyes": BODIES["half"]["eyes"], "brows": BODIES["half"]["brows"],
                   "mouth": BODIES["half"]["mouth"], "mouth_region": BODIES["half"]["mouth_region"]},
    "shocked": {"pose": "full", "eyes": BODIES["full"]["eyes"], "brows": BODIES["full"]["brows"],
                "mouth": BODIES["full"]["mouth"], "mouth_region": BODIES["full"]["mouth_region"]},
    "eager": {"pose": "swim_up", "eyes": [(262, 132, 40, 38), (330, 102, 40, 42)],
              "mouth": (300, 160), "mouth_region": [(300, 205, 56, 52)]},
    "sleepy": {"pose": "drift", "eyes": [(608, 270, 50, 50), (705, 290, 38, 42)],
               "mouth": (665, 330), "mouth_region": [(665, 348, 40, 26)]},
    "ecstatic": {"pose": "boost", "eyes": [(1522, 152, 34, 42), (1590, 135, 28, 32)],
                 "mouth": (1565, 185), "mouth_region": [(1567, 240, 55, 60)]},
    "dizzy": {"pose": "bonk", "eyes": [(185, 800, 47, 42), (268, 785, 36, 36)], "mouth": None},
    "fierce": {"pose": "mega", "eyes": [(628, 600, 34, 40), (705, 612, 28, 25)],
               "brows": [[(625, 580, 40, 20)], [(705, 590, 32, 20)]],
               "mouth": (668, 648), "mouth_region": [(668, 695, 52, 52)]},
    "wild": {"pose": "fever", "eyes": [(1130, 680, 42, 42), (1208, 668, 30, 38)],
             "brows": [[(1122, 636, 36, 16)], [(1206, 628, 28, 16)]],
             "mouth": (1165, 722), "mouth_region": [(1165, 772, 65, 55)]},
    "faint_x": {"pose": "faint", "flip": "v", "eyes": [(1478, 758, 38, 38), (1555, 745, 36, 36)], "mouth": None},
    "star_eyes": {"pose": "story_star_eyes", "eyes": [(658, 175, 62, 65), (758, 150, 45, 50)],
                  "mouth": (745, 215), "mouth_region": [(748, 280, 55, 68)]},
    "scream": {"pose": "story_scream", "eyes": [(1580, 138, 60, 58), (1663, 135, 38, 58)],
               "mouth": (1605, 200), "mouth_region": [(1605, 265, 78, 68)]},
    "rage": {"pose": "story_rage", "eyes": [(1582, 617, 40, 35), (1652, 620, 28, 32)],
             "brows": [[(1580, 585, 45, 20)], [(1660, 590, 35, 20)]],
             "mouth": (1610, 650), "mouth_region": [(1612, 705, 68, 58)]},
    "closed": {"pose": "story_splash", "eyes": [(1103, 605, 37, 37), (1168, 645, 25, 25)],
               "exclude": [(1128, 678, 48, 16), (1108, 645, 14, 12)], "mouth_name": "happy", "mouth": (1135, 655), "mouth_region": [(1140, 670, 40, 25)]},
    "squeeze": {"pose": "story_tank_bonk", "eyes": [(318, 245, 30, 32), (368, 232, 28, 34)], "mouth": None},
}

SKIPPED = {
    "stuffed": "gulp's face is one huge cheek ball over the whole front of the body, with the eyes half behind it: "
               "there is no eyes/mouth pair to cut, and the cheek can't sit on another body without replacing it",
    "dizzy mouth": "bonk's tongue lies on the body's bottom outline, so it can't be cut without that outline",
    "faint_x mouth": "faint's tongue hangs down from an upside-down face; turned upright it would point up",
    "squeeze mouth": "the tank bonk's mouth is behind the tank glass and its burst",
}

# The idle chatter mouths the game cycles, by name -> the mouth texture (None: no approved art yet).
IDLE_MOUTHS = {"grin": "grin", "smile": "sleepy", "open_grin": "eager", "o": "shocked", "determined": "determined",
               "stuffed": None}
# The blink, open -> half -> closed (open is the body's own eyes).
BLINK = ["sleepy", "closed"]

# Fits judged by eye on the contact sheet and seam crops that don't look natural: (body, layer, face) -> why.
RED = "the source face's skin is red (rage): red flecks stay between the brows and round the eyes"
CREAM = "the source face's skin is pale cream (scream) and a tear is drawn over one eye"
EDGE = "the mouth runs past this body's edge and is cut off there"
REJECT: dict = {
    **{(b, "eyes", "rage"): RED for b in ("small", "half", "full")},
    **{(b, "eyes", "scream"): CREAM for b in ("small", "half", "full")},
    **{(b, "eyes", "ecstatic"): "boost's head outline touches its eyes and comes along as stray arcs over the brows"
       for b in ("half", "full")},
    **{(b, "mouth", "happy"): "splash's mouth is half hidden under its squint and reads as a nose and a smirk fragment"
       for b in ("small", "half", "full")},
    **{(b, "mouth", m): EDGE for b in ("small", "puffup_0", "puffup_1") for m in ("scream", "rage", "fierce", "ecstatic")},
}
