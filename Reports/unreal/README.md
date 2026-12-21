# Tin Can Motors on an M5 Pro

On 21 December 2026 Unreal Engine 5.9 saved the studio as an editable level and opened it again in a fresh offscreen editor. Each process reported **Metal**, **SM6** and **Apple M5 Pro** in both GPU captures. The nine imported parts contain 6,703 source triangles. The set includes the Midge GT with four independently pivoted wheels, the service garage, a red phone box and the Wheal South mine.

| Editor test | Ray-traced shadow passes off | Ray-traced shadow passes on |
| --- | ---: | ---: |
| [Save the new map](save.json) | 0 | 3 |
| [Reopen the saved map](result.json) | 0 | 3 |

The test checks `r.RayTracing.Shadows`, captures a fixed camera and runs `DumpGPU` for each state. Each of the three enabled events read `RayTracedShadow (spp=4) 1014x545` in the editor viewport. Each run also checked for a scene base pass. These are GPU event names, not timing samples. The separate stills are **1920 × 1080**.

| [Shadows off](off.png) | [Ray-traced shadows on](on.png) |
| --- | --- |
| ![Midge GT with conventional shadows](off.png) | ![Midge GT with hardware ray-traced shadows](on.png) |

Look along the driver's mirror, the side of the car and the lamps above the service bays. In the reopened pair, 158,744 pixels had a difference greater than eight in at least one RGB channel. Repeated captures also differ with identical settings. The GPU events establish which shadow path ran. Reflections in this Unreal studio use screen space.

The game has its own Metal renderer and a separate performance profile. This is a lighting and asset exchange test. There is no playable Unreal port. See the [reproduction steps](../../Tools/Unreal/README.md) and [import manifest](parts.json).
