# Kite over the A30

Kite joins a three-star pursuit in free roam. Look for the yellow fuselage, follow the pool of light or listen for the two rotors. An officer can keep a search alive for up to three extra seconds if the beam is on the reported car and a clear sightline remains. A roof or ridge breaks the sightline. Leaving the car can leave the aircraft searching the wrong street. The helicopter cannot arrest Jo. Story jobs keep their authored pursuit rules.

## Camera studies

All the [paired views](matched.csv) use the same camera, rain, clock and sun position on both sides. The left half predates the aircraft. The right half shows the working rotor, cabin and lights. The [cabin study](cabin/05-glass.jpg) compares two revisions of the same aircraft, including the crew behind the new windscreen. [Fourteen final cameras](cameras.csv) cover daylight, night, wet streets and the A9. The [Blender model](../../../art/Models/kite.py) exports 6,435, 1,528 and 308 triangles at the three detail levels.

## Does anything actually block the light?

Run `./run.sh --kite-proof --quality 3 --out Build/Beam` on an RT-capable Mac. The lamp, light cone, fog, camera, sun, reflections, shadows and all geometry stay in place. Flag 32 controls just the Metal ray test between an illuminated surface and the aircraft lamp. A foreground car should leave a shadow in the beam on the road. Turn to the second bearing and the shadow moves. Remove the aircraft and there should be no change.

| Fixed scene at 1920 × 1080 | Ray disabled | Ray enabled | Pixels changing by more than 8 levels | Repeated pair, same setting |
|---|---|---|---:|---:|
| Midge | [Open](01-midge-open.jpg) | [Traced](01-midge-traced.jpg) | 222,259 | 0 |
| Port bearing | [Open](02-port-open.jpg) | [Traced](02-port-traced.jpg) | 167,162 | 0 |
| Empty sky | | | 0 | |

The [test](../../../Source/KiteQA.swift) reads the GPU result before image compression. The JPEGs are smaller viewing copies. [Results on an Apple M5 Pro](kite-proof.txt) include individual capture timings. Use a warmed frame sequence for performance comparisons. The mist is analytic on every preset. The lower presets keep the visible beam and use the same CPU visibility rules for gameplay.
