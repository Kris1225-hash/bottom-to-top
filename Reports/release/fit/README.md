# Last checks on the coastal models

The [first set](../first/README.md) included 36 street scenes and 618 detail views. We reviewed the four requested pairs, the contact sheets and close views of the two coasts. The changes below went through Blender and the native renderer again. These local comparisons isolate changes made during that review.

## Kirkwall

The first [view from the street](orkney.jpg) had a bare gable beneath an existing stack. The revision adds an external chimney breast, sandstone trim, a small sash, a high vent and dressed stones at the other corner. The first trial sash was lit in daylight. It now uses the other windows' material. Four extra cameras check each end by day and at dusk. The [eight final views](angles.jpg) include both ends of the building, the reshaped bow and the ramp.

The local envelope stays at 11.46 m across the gables. Near and middle counts went from 476 and 116 to 542 and 146 triangles. The distant model stays at 26. The footprint, yard door and chimney stack keep their previous positions. Two album photographs changed.

## Northline

The [first hull revision](fairing.jpg) adds sections at the flare and smaller plates below the stripe. The outer panels split on the raised diagonal. At sea the [vehicle deck and ramp](cameras.csv) retain their attachment points. A first [round trip to each district](crossings-first.txt) covered six driving routes and three passenger returns. The recorded driving runs used one rendered frame per twelve input ticks.

A closer [bow view](stem.jpg) revealed triangular patches just below the jackstaff. The outside plate and the cream inner return [shared the same plane](closure-before.txt). The inner return now closes 12 cm aft, with a cap across the top. This repair adds two triangles per detail level. The hull, swinging ramp and radar together use 6,305 triangles near, 1,714 middle and 598 distant.

The [mesh check](../../../Tests/CoastalProfiles.swift) samples the packed geometry independently of the pictures. It casts 540 lines through the forward cap at three levels and tests 2,508 sections of the sides at the two higher levels. It checks both gable windows, the flue and the loft vent. See the [measured result](closure-after.txt) and [all 66 round trips through Blender](studios.txt).

## Two details retained

The dark rectangle at Tide FM is the view through the open entrance. Floor to head is 2.61 m. The door leaf lies against the inner wall. Keeping the opening clear preserves the walk from the forecourt to the mixing desk. The grey panel on the right of the wet Truro picture is the back of a junction sign. Its two posts and clamp rails are visible at road level.
