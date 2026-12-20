# Keeping the ray scene near its origin

The rain run south of the A66 was the slowest of the eight stops. I tested several layouts at the same resolution, without dropping visual geometry. The wet road, passing cars, buildings, terrain and player cast shadows and appear in the reflection queries in every full pass.

| Experiment on the Pennine fixture | GPU mean, ms | GPU p99, ms |
| --- | ---: | ---: |
| World coordinates | 4.438 | 8.163 |
| Local scene for moving objects only | 2.455 | 3.732 |
| Local scene for static terrain and props only | 4.112 | 7.618 |
| Both groups local | 2.019 | 2.411 |
| Both local and a separate player structure | 2.075 | 2.603 |
| Both local and separate traffic structures | 2.106 | 2.545 |

Each row was a separate 540-frame moving run on an Apple M5 Pro at 1920×1080, with 90 warm-up frames excluded. The peak geometry stayed at 177,584 visible triangles and 124,368 triangles in the ray structures. This experiment compared implementations during development. Hardware timestamps establish the differences. They do not tell us the internal hardware cause.

The shipping code moves every batch near zero while building its bottom-level acceleration structure. A 32 m grid keeps offsets exactly representable. A translation on the matching top-level instance puts it back in the same place. The original world-space vertex stream supplies normals, materials and positions for raster drawing. The shader fetches the source triangle by instance and primitive number. Both sun shadow queries and full closest-hit reflections remain enabled.

The [paired tour](local-rt-paired.txt) compares revision 95c7d2c with the woodland build after this change. [Pixel agreement](local-rt-pixels.txt) instead compares the two coordinate implementations using the same woodland assets and shaders. Of 22,809,600 samples, 136 pixels differed in at least one channel. 95 differed by more than 8 out of 255, all in the ferry view. A separate ray toggle still changed 320,678 pixels in the ferry view and 324,652 on the wet road. The sun visibility switch changed 109,355 pixels. Small hit differences at edges can occur with floating point geometry.

For matched PNG sets with identical cameras.csv use the following commands.

~~~sh
swiftc -O -swift-version 5 Tools/FrameDiff.swift -o Build/FrameDiff
Build/FrameDiff Build/SpatialProof/all Build/SpatialProof/local
~~~

The timings are GPU command-buffer durations. They exclude screen presentation and display refresh. The full matched game tour and live window measurements are separate.
