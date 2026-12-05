"""The approved character sheets cut_poses.py reads: per sheet, the poses in grid order with their options."""

# Per sheet, the poses in grid order (rows top to bottom, left to right). Per pose: facing, with_prop, and for Puff
# the stage, a point inside his ball (sheet px) where the ball is measured, and the angle: the body's heading in the
# drawing, degrees clockwise (nose down) from level, measured by eye (the rig turns it back so a swap keeps the heading).
# main_only: keep only the piece holding the ball, so detached marks (stars, sweat, dashes, speed lines, sparkles) are
# dropped and the game draws its own effects; poses with a prop keep everything.
SHEETS = {
    "puff-base.png": {"char": "puff", "grid": (3, 1), "main_only": True, "poses": [
        ("small", {"stage": "small", "ball": (300, 515), "angle": -5}),
        ("half", {"stage": "half", "ball": (790, 500)}),
        ("full", {"stage": "full", "ball": (1340, 470)}),
    ]},
    "puff-actions.png": {"char": "puff", "grid": (4, 2), "main_only": True, "poses": [
        ("swim_up", {"stage": "half", "ball": (270, 230), "angle": -40}),
        ("drift", {"stage": "half", "ball": (615, 270), "angle": 30}),
        ("gulp", {"stage": "half", "ball": (1060, 270), "facing": "left"}),
        ("boost", {"stage": "half", "ball": (1530, 240), "angle": -20}),
        ("bonk", {"stage": "half", "ball": (190, 730), "fit": "area"}),
        ("mega", {"stage": "full", "ball": (600, 690), "angle": -10}),
        ("fever", {"stage": "half", "ball": (1110, 710), "angle": -12}),
        # Belly up with the face on the right: a left-facing body rolled over.
        ("faint", {"stage": "half", "ball": (1460, 740), "facing": "left", "angle": 180}),
    ]},
    "puff-story.png": {"char": "puff", "grid": (4, 2), "main_only": True, "assign": [((440, 700, 860, 880), "story_flight")],
                         "marks": [((1182, 482), "story_splash"), ((1137, 514), "story_splash"), ((1001, 521), "story_splash"),
                                   ((920, 547), "story_splash"), ((398, 745), "story_crack_puff")], "poses": [
        ("story_tank_bonk", {"stage": "small", "ball": (300, 290), "with_prop": "tank", "clip": 110}),
        ("story_star_eyes", {"stage": "half", "ball": (660, 260)}),
        ("story_cape_dream", {"stage": "half", "ball": (1090, 230)}),
        ("story_scream", {"stage": "half", "ball": (1560, 230)}),
        ("story_crack_puff", {"stage": "full", "ball": (200, 660), "with_prop": "cracked glass", "panel": True}),
        ("story_flight", {"stage": "small", "ball": (690, 590), "with_prop": "sushi conveyor"}),
        ("story_splash", {"stage": "small", "ball": (1100, 620), "with_prop": "ocean"}),
        ("story_rage", {"stage": "full", "ball": (1580, 660)}),
    ]},
    "crab.png": {"char": "crab", "grid": (3, 2), "poses": [
        ("neutral", {}),
        ("sigh_tank", {"with_prop": "tank", "body": (790, 360), "radius": 125}),
        ("oh_no", {}),
        ("blasted", {}),
        ("shop_counter", {"with_prop": "counter", "body": (770, 790), "radius": 120}),
        ("impressed", {}),
    ]},
    "chef.png": {"char": "chef", "grid": (3, 2), "marks": [((124, 550), "net_miss")], "poses": [
        ("arms_crossed", {}),
        ("chalkboard", {"with_prop": "chalkboard", "body": (650, 300), "radius": 220}),
        ("knife_point", {}),
        ("net_miss", {}),
        ("soaked", {}),
        ("offering", {"with_prop": "counter", "body": (1200, 750), "radius": 190}),
    ]},
    "blitz.png": {"char": "blitz", "grid": (3, 2), "poses": [
        ("smug", {}),
        ("rocket_wink", {}),
        ("tv_wink", {"with_prop": "tv", "body": (1270, 280), "radius": 170}),
        ("crying", {}),
        ("laughing", {}),
        ("glide_by", {}),
    ]},
}
