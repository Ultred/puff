The run's rules: the fixed-step clock, the speed ramp, the score and stats, and the seeded generator (`generator*.gd`, `opening.gd`) that places hazards and pickups ahead of Puff.

## One fixed step
1. `puff.floor_y = field.floor_at(puff.distance + puff.puff_x)`, then `puff.step(swim, puff_held, dt)`.
2. `for request in generator.advance(puff, field)`: hand each spawn request to its owner (below).
3. `field.step(dt, puff)` (the `HazardField`), then the pickups' own step.
4. `for event in field.drain_events()` (names are `Events.HAZARD_*`):
   - `hazard_hit`: `if puff.hit(): game over` (cause: `event.hazard`). If `event.lose_linked`, `pickups.lose_linked(event.link)`.
   - `hazard_beaten`: `score.add(event.points)` if present, `score.award(event.award, puff)` if present, `stats.add(stat, n)` for each of `event.stats`; `push_vy` (the seabird dropping a big Puff) sets `puff.swim.vy`; `lose_linked` as above (a Mega-smashed clam).
   - `hazard_warned` (`first` is true the first time that kind warns this run, for the hint) and `hazard_struck` are for the view: markers, sounds, shake.

## Spawn requests
`Generator.advance()` returns plain dictionaries with String keys; the generator never builds a pickup itself.

| Key | Meaning |
|---|---|
| `kind` | `bubble`, `pearl`, `clam_pearl`, `buried_pearl`, `o2_tank`, `shield` or `mega` |
| `x` | world x (includes distance) |
| `y` | centre y for one pickup; the formation's centre when given (absent: the formation picks a height in its band); the floor at `x` for `buried_pearl`; the clam's middle for `clam_pearl` |
| `formation` | optional: a shape id from `data/formations.json` or `"pick"`; the request is then a whole set of `kind` in that shape |
| `link` | optional: the generator pick it came with (`clam_pearl` carries its clam's group), matched by `hazard_hit` / `hazard_beaten` events' `link` |

- `pearl`, `clam_pearl`, `buried_pearl`, `o2_tank`, `shield`, `mega` go to `PickupField.spawn(request)`; each pickup keeps the request's `link`, so `PickupField.lose_linked(link)` finds them.
- `bubble` (`BubbleStream.KIND`, always with a `formation`) goes to `BubbleStream.add_set(request)`, not `PickupField`; the generator is the only thing that places bubbles.
- The generator picks the random power-up (`o2_tank` or `shield`) itself, and sends one `buried_pearl` request per pearl.

`RunState.step` (`core/run/run_state.gd`) does all of this, in this order; the run scene only steps it and draws.
