# Wildlife group for the Highland Line

Thank you. I baked the revised forklift in Blender and every tyre and both tines passed contact at both distances. The working lamps cast a lovely shadow through the weigh house. The last job had 16,000 ticks of clean in-game testing.

One asset group. Our route from Cornwall to Dunnet Head goes through the Cairngorms. On the A9 past Blair the player must slow for a red deer herd. For this stop I need an original character rig for the animals. Read art/STYLE.md, same game and Blender conventions as the courier. Make only art/Submissions/deer.py. Read, Edit and Write only, please keep it in this session. No shell or subagents. I'll handle the terrain, Blender, rig motion, engine and tests.

Two related models called 'stag' (adult male red deer) and 'hind' (adult female). Two levels each. Budgets in triangles are 1840 and 510 for the stag, 1360 and 380 for the hind. These should look like live red deer in Scotland with long fine legs, short tails, light tan rump patches, watchful softly tapered heads, well set dark eyes and very distinct ears. The stag has branching swept, tapering antlers with some tines pointing forwards, thick neck, dark chocolate mane. Hind slimmer, no antlers. Keep the stylisation of our grazing ewes. Faceted tapered rings work well. A good S-curve and good joint placement matter a lot here. No geometric text. Neutral pose calm with head held up. Hooves rest on y=0 and face +Z.

Scale. Aim for about 1.23 m at the stag's shoulder, nose to tail length roughly 2 m and up to 2.42 m including antlers. Hind about 1.03 m at the shoulder. The origin on the ground between front and rear feet. The centre of the ribcage sits roughly above it. All parts and primitives authored in root coordinates via a.part(name, pivot) before shapes as for people. Do not subtract the pivot. Match joint names and locations between distances.

Eleven parts on each model at both distances.
* body (pivot at zero) carries torso, tail and rump. Neck from the upper chest with pivot inside it called 'neck' including mane.
* 'head' pivot where the skull meets the neck, carrying eyes, muzzle, ears and any antlers. The head will pitch separately, and turn left and right. The neck can tip down about 50 degrees. Please leave overlapping geometry at the joints.
* Four legs each split into upper and lower at the front carpus or rear hock. Names 'lf','rf','lh','rh' above, 'lf_lower','rf_lower','lh_lower','rh_lower' below, l for x negative, r x positive, f for fore z positive, h for hind z negative. Upper pivots inside shoulder or hip, lower pivots at carpus or hock. Front lower legs nearly vertical. Back leg has characteristic backward hock and steps forward to the foot. Please leave overlap at joints for turning. Each sole touches y=0. Both distances with a recognisable dark hoof. Calm standing pose in local coords, legs apart across X. Keep the soles in nearly matching locations for the two distances. Use integer colours, 'matte' or 'rubber'. Avoid bright orange or cartoon eyes. A stepped dark/light silhouette through the body and neck will help.

Tell me the hoof centre coordinates and any extra integration notes. Thanks.
