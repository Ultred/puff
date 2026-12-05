# Hazard animations and pieces

The hazards' frame animations and cut pieces, straight out of the approved ChatGPT sprite sheets in `art/approved/sprites/` (white background, one row each). Never redraw, smooth or regenerate a frame here; only re-cut. Built by `cut_hazard_anims.py` (with `trap_pieces.py`, `net_pieces.py`, `tiles.py`); edit the code and re-run, never the PNGs.

```
python art/hazard_anims/cut_hazard_anims.py
```

Needs Pillow, numpy, scipy and scikit-image (about 30 s). A sheet that isn't there yet is skipped. It stages `frames/<anim>/` in `build/art/hazard_anims/` (not in git), the game copies in `game/assets/hazards/anim/<anim>/` (lossless, mipmaps), the manifest `game/assets/hazards/anim/anims.json` (read by `game/scenes/actors/frame_anim.gd`), `preview_<anim>.gif` (also in `build/art/hazard_anims/`) at the game's size, and `frames/net_pieces_tile_stack.png` (six net tiles stacked, to check for a seam).

- `clam_chomp` (`clam_chomp.png`, 6 frames, registered on the base): each frame's mouth opening (`mouth_px`, from the lower lip up to the next lip band, median over the middle columns) and its middle (`mouth_y`). Not shown in the game now (the Chef's trap replaced the clam's look); kept for decoration.
- `chef_trap` (`chef_trap.png` + `chef_trap_ext.png`): the open frame's top jaw (teeth line `teeth_y`, where the cage meets its dome `join_y`) and bottom jaw (cut above its sand), the snapped and bounce frames (`snap_3`, `snap_4`: `top_join`, `bottom_join`, `bite_y` where the jaws meet), and the cage: `section` (a seamless tile, cut between rows one repeat apart that match best, `seam_diff`), `cap` (`surface_y` sits on the water's surface) and `foot` (`floor_y` sits on the sand), scaled so the section's slats are the jaws' width (`scale`). Every piece has `centre_x`. Frame 4's splinters are handed to it by box (`extras`).
- `jelly_swim` (`jelly_swim.png`, 8-frame loop, registered on the bell): loose tentacle strands go to the nearest frame.
- `net_pieces` (`net_pieces.png`): `top`, `tile`, `bottom`, `bulge`, holes see-through; the tile is seamless (`period`, `seam_diff`); each piece's `scale` makes its diamond width the tile's, `left_x` is its mesh's left side, and the bulge's `phase` puts it on the tile's grid.
