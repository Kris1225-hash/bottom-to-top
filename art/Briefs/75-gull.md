# Group 75 · Off the pier

Thanks for Kite. The next animal is the bird that owns a chip shop in every British port. One herring gull, in flight and standing, in the same strong graphic style as the animals, the crew and the ferries. I'll animate everything and make the behaviour and calls. The bird might coast level on the updraft over Dunnet, roll at the wingtip in the ferry's wake, stretch forward to take off on the Lizard, or stand quite close to Jo doing that suspicious one-eyed look.

Use art/STYLE.md, Tools/atelier.py and existing recipes as reference. Standalone original Blender recipe in **art/Submissions/gull.py** only. No internet, commands, settings, other agents or files. No lettering. Deliver both assets through one `create(a)`. Please leave readable hardpoints and notes at the top. Make sure the models have real volume. The bird should feel like a living adult bird of a real species. Avoid a toy, goose, pigeon or eagle silhouette. Yellow eye and yellow bill with a red spot, pink feet, slate and pearl grey mantle, white head, dark outer primaries with white mirrors. Aim for bold shapes in the outermost LOD, and spend the near budget on believable head proportions, a hooked bill with a different lower mandible, expressive canthus, short sloping forehead, narrow upright neck, overlapping feathers, correct angled wrist, tail and legs. A few real cutouts between the splayed feathers when near. Keep a united silhouette in flight.

## The flying model

Name `gull`, metre scale as usual, +Y up, +Z forward, +X bird's right. Origin in the torso at wing height. Tip to tip 1.48 m, nose to tail around 0.63 m. 1650 / 470 / 104 triangles maximum for levels 0/1/2, six pieces at every level.

- `body` pivot zero is the torso, tail fan, tucked feet and neck. `head` rotates around the top of the neck.
- `armR` and `armL` rotate at either shoulder. `tipR` and `tipL` rotate relative to the arms at the wrists. The part pivots in the pack are absolute points on the unposed bird. Wings extend to either side in glide pose. Make each join forgiving with overlap through a flap from 26 degrees down to 41 degrees up at the shoulder and up to 27 degrees of bend at the wrist. I'll do animation in the game. The primaries should reach past the wrist and sweep back a little.

## The standing model

Name `quaygull`, two levels at 1380 / 350 triangles maximum. Same individual. Pivot on the floor between feet. Always two pieces, `body` including both legs and feet and folded wings and neck, and `head` turning at the top of the neck. Pink legs and webbing, naturally balanced and taller than the flying model. Feet meet the floor even in LOD 1. A realistic neck, no gap at the chin when tilted down 25 degrees or turning the bill 45 degrees either way.

Supply exact axes, pivot centre and offsets for bill, eye and shoulder. Include which parts are siblings or children. Economy matters, I'll put small flocks in the world. No blended decals, no lamps, no dependency on actual time or randomness in Python. I'll arrange Blender bakes, triangle counts, sweep and render tests.
