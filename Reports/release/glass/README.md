# The clear windscreen build

The signed Mac game uses the Swift and Metal sources at `f6687b6`. This revision changes the pilot boat glass. It keeps the driving code, jobs and all Blender assets from the [preceding release](../archive/README.md). The [101-file check](package.txt) covered the extracted app, guide, credits and controls. All [101 checksums](files.sha256) also passed in the staged Play folder. The extracted executable [rendered on Cruise and Metal RT](metal.txt).

The [offline source rebuild](source/README.md) matched the complete application, including the signature. Its 66 Blender scenes and the [16 films and score](../films/README.md) are included in the local delivery. The source zip contains the scenes and recording tools. The films live in **Play**.

The [M5 Pro performance report](performance/README.md) compares the original, previous and current art in both run orders. On Metal RT at 1920 × 1080 the current build used **4.04 ms of GPU time** per frame across eight moving scenes, against **4.06 ms** before the art pass. Memory and CPU costs increased. The [preset table](performance/README.md#all-four-presets-on-the-current-build) includes the slow frames.

## What changed at the helm

[The close comparison](launch/README.md) shows the fault at the foot of the windscreen, how the glass draws now and how to repeat both checks. The amount of geometry drawn stayed constant. The two glass triangles no longer occlude reflected light or cast an opaque shadow.

## Tests

All [13 test groups](checks/suite.txt) passed. These include [810 job and save checks](checks/jobs.txt), [82 controller checks](checks/controls.txt), [ferry boarding](checks/sailing.txt), [junctions](checks/junctions.txt), [the continuous route simulation](checks/trip.txt) and [27 checks of the glass position](checks/renderer.txt). The [atlas](checks/atlas.txt) measures 44,519 metres on the spine, 150,740 metres of roads in total and 54 detours.

The [28 packaged activity tests](activities/README.md) also passed on the extracted game. They covered 683 labelled views and two separate street lighting masks. The [twelve changes selected for review](activities/helm.jpg) all show the pilot boat. The [offshore replays](launch/README.md#checks-with-spray-at-every-step) matched all four affected first-person views exactly across repeated runs at full cadence.

## Art comparison

![The comparison viewer open on wet Truro](viewer.jpg)

The Mac app extracted from the zip supplied all 661 new views. The cameras matched the earlier, pre-art capture at `95c7d2c` on eye, target, lens, time, rain and resolution. The [36 street records](../streets.csv) and [625 studies](../studies.csv) kept the same labels. The [native viewer check](viewer.txt) indexed the new images, opened and split the four favourites, tested search and ran both window sizes.

I also compared the new PNGs with the last version **after** the model upgrade, to isolate this glass fix.

* In [36 street views](streets.csv), 34 matched on every pixel. Five pixels changed by one level in night Milton Keynes. The ramp changed at 22 pixels with a maximum difference of six. Wet Truro, the ferry at sea and the A9 bridge matched exactly.
* In [625 studies](studies.csv), 604 matched on every pixel. The two frames flagged for review show the boat [from the bow](launch/pilot-bow.jpg) and [from the stern](launch/pilot-motor.jpg). In both cases the wheel, console and scenery are now visible through the glass. The pane is also visible in more distant harbour shots.

For a closer look at the first four pairs, open **Play/Comparisons/Light table.app**. Use keys **1** to **4** and drag the divider.
