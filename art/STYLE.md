# Hard Shoulder FM • Art direction 01

**A coast road in enamel, slate and salt.** A British road trip illustrated like a hand-built model railway photographed at eye level. Give the player a reason to pull over. The visual test is a moving view from seven metres behind a car and two metres above its roof. A second test is the close view from a person on foot.

## Shape and finish

Start with a readable thumbnail. Shape the planes that face the player first. Give each body a distinct stance, generous wheel cutouts and inset glass. Use a strong roofline, a waist and deep eaves. Keep the silhouettes convincing from all four sides, above and in reflection. Use geometry to create real highlights. Every broad flat colour gets a quieter neighbour. Preserve purposeful flat areas between details.

* Use one chamfer ring at a change of plane, two where a roof, shoulder or bow catches a highlight. Favour broad flat facets. On cars, cut corners by 60–160 mm, shoulder edges by 24–65 mm and raised trim by 12–28 mm. Keep lamps about 80–180 mm tall and visibly inset in a darker surround.
* Building corners and plinths can take a 100–240 mm return. Sills should project 80–160 mm. Vary roof pitch and ridge heights within a terrace. Slate roofs are 80–160 mm thick at the fascia. Chimneys should project cleanly above the silhouette.
* Character limbs taper from shoulder to wrist and thigh to ankle. Let the cuffs overlap the joints. Use a 20–45 mm bevel at the jaw, hairline, jacket and sole. Aim for about 6½ heads of height. Preserve the mustard courier jacket, navy backpack and red trainers. Use inclusive, varied adult silhouettes for pedestrians.
* For the ferry, build a curved, flared stem with a real keel, a stern vehicle opening and a hinged loading ramp. Broad painted bollards, working deck marks, rails, wheelhouse and funnel carry more weight than tiny rivets. Preserve the car and the van on deck. Keep the wake separate.
* Leave 15–35 mm between layered exterior surfaces. Avoid coplanar decals, unsupported faces, missing backs, zero-area triangles and detail that flickers at speed. A visible seam should describe an assembled part. Use a minimum rail thickness of 45 mm at close range.

## Palette

The renderer expects sRGB hexadecimal colours via the existing rgb() helper. The sky and sun apply the lighting. These are starting swatches. Vary stone warmth, paint value and weathering slightly within a street.

| Use | Swatches |
| --- | --- |
| Deep ink, tyres, slate, cool trim | #101D28 · #1D232B · #344754 · #647880 |
| Salt white, cream, granite, ashlar | #F4EFE2 · #E4D7B6 · #8E8C82 · #B09876 |
| Red brick, oxide, clay, harling | #984F3A · #BC6446 · #AD7052 · #DDDDCF |
| Harbour blue, racing green, sea glass | #16495D · #1A544B · #398D8A |
| Warm amber, safety yellow, scarlet | #F4A12C · #FECB4E · #D8422A |
| Moss, heather, peat, faded sage | #657344 · #965F7B · #654C44 · #849F91 |
| Cool window glass, weathered zinc, chrome | #234457 · #7F9092 · #B7C8CD |

Reserve the highest saturation for player vehicles, courier kit, signals, signs and doors. British plates use a yellow rear and a pale front. Vehicle paint and workshop resprays must remain live. Keep original names and emblems throughout. Avoid real marques, logos, borrowed models or imitation franchise assets.

## Scale and pivots

One Swift unit equals one metre. Coordinates are right-handed in world space. Local +X goes to the right, +Y up and +Z forward. Yaw zero is north, positive yaw turns towards +X. Rotations use radians. Supply local points to Mesh primitives. tri(), quad() and segment() take already transformed points. Use t.at() for those, or use panel() and beam() with local points. Restore mesh.t on return. Keep supplied pitch, roll and scale.

| Asset | Origin and fit |
| --- | --- |
| Vehicles | Ground at the centre of the footprint. Front faces +Z, wheel axles along X, wheels touch y=0. Match Vehicle.width, length and height. Mirrors can project 120 mm. Front wheels steer. All wheels spin. |
| Pedestrians | Between the soles. Eyes face +Z. Height near 1.75 m before scale. The engine supplies airborne height. Pose with phase, pace and jump. |
| Ferry | Midships at the waterline. About 29 m long, 11 m beam. +Z bow, stern near z=−14, deck y=2.66. Keep the original waterline motion. |
| Buildings and towers | Ground at footprint centre. Main door on +Z. Lot.size is width, wall height and depth. Stay within collision bounds except small eaves and trim. Sink plinths about 0.8 m into the terrain. |
| Bridge | Metres in the existing crossing coordinates. Anchor to the sampled road height. Keep supports clear of both lanes and leave 5.5 m clear above the full carriageway. |

## Geometry budgets

Count rendered triangles, including caps. Boxes normally cost 12, a capped cylinder costs four per side. Keep moving geometry economical because the Metal RT preset rebuilds the moving acceleration structure every frame. Static geometry streams in 128 m tiles. Keep silhouettes consistent between distance levels.

| Asset | Close / hero | Mid | Far |
| --- | ---: | ---: | ---: |
| Player car and sports variants | 3,200–5,500 | 650–1,150 | 100–200 |
| Van, patrol, cab, freight truck | 3,200–5,800 | 700–1,300 | 110–230 |
| Courier | 1,200–2,200 | 550 | 180 |
| Pedestrian | 450–850 | 170–310 | cull |
| Ferry excluding deck vehicles | 5,000–9,000 | 2,200 | 650 |
| Terrace, croft or shop per lot | 450–1,050 | 120–290 | 35–85 |
| Larger town or office block | 600–1,450 | 140–370 | 50–115 |
| Tripod recorder, with rotating capsule | 1,330 | 285 | cull |
| Walk-up street prop | 350–1,350 | 90–285 | cull |
| Traffic board, bollard or beacon | 90–360 | 24–100 | cull |
| Sheep, per grazing pose | 300–410 | 70–96 | cull |
| Gate, bale or stile | 135–300 | 40–110 | cull |
| Roadside tree | 135–280 | 40–78 | 18–32 |
| Standing stones and lintels | 85–150 | 26–40 | cull |
| Flowering gorse and heather | 270 / 330 | 44 / 42 | cull |
| Split Club timing arch | 640 | 218 | cull |
| Split Club split pennant | 186 | 63 | cull |
| Kelham Works walk-in melt shop | 5,800 | 1,680 | 320 |
| Moving bridge, trolley, magnet, salvage chest | 920 / 480 / 310 / 270 | 260 / 140 / 90 / 68 | cull |
| Yard forklift, coil stillage, loading skip, weigh house, pallet | 1360 / 440 / 360 / 1620 / 228 | 344 / 124 / 96 / 438 / 64 | cull |
| Highland red stag / hind | 1,840 / 1,360 | 510 / 380 | cull |
| Small verge tuft / bloom | 10 / 29 | cull | cull |
| Granite tor | 154 | 36 | cull |
| Weathered stone | 42–100 | 12–27 | cull |
| Lighthouse, radio station or landmark | 1,600–4,200 | 550–1,250 | 140–300 |
| Bridge span and both pylons, extra over road | 4,000–7,000 | 1,200–2,600 | 300–700 |

Prioritise the vehicle in the chase camera and facades on the pavement. Cull fine details at distance. Preserve the existing detail flags and culling. On the M5 Pro, the pre-upgrade eight-scene Metal RT benchmark at 1920×1080 averaged 2.64 ms of GPU work and 6.07 ms at p99. Aim to stay within roughly 20% on the same scenes. Integration will measure the frame cost.

## Field checks

Use five-bar gates with both ends inside a continuous boundary. Set hinged posts into the ground at both terrain resolutions. Stiles span a pedestrian opening with room to jump from either side. Keep sheep legs planted and both grazing poses in the same paint and triangle order. The engine blends the neck and head between exported positions. A round bale shows its rolled ends along the local X axis.

Keep the centre of each trunk over the origin for the first 1.8 m. Sink roots 750 mm into the slope. Touch every foliage mass to a branch or an overlapping crown. Run `./test-art.sh` to check the actual exported surfaces at all distances. Set broad crest trees against asymmetric groups of conical spruce. The far silhouette sets the proportions of the near version. Treat the Y extent as the height above ground and allow a small buried section underneath.

## The quiet mile

Wildlife at the forest gate should be recognisable by silhouette from the passenger window. Use warm russet summer coats, a pale rump, a deep umber mane on the stag and grey-brown ears with cream edges. Reserve a black glint for the nose and eyes. Each limb has a pivot for the shoulder or hip and another for the carpus or hock. Keep the total silhouette of the four legs distinct. Every hoof touches y=0 in the neutral pose. Aim the head toward +Z. The pitch of the neck and the head, step length and gait come from the game.

## Kelham Works

Sheffield has a deep red brick melt shop that still feels active when approached on foot. Use soot-darkened reveals, buff lintels, iron stanchions, oxide steel, petrol paint, cream job numbers and small amber light sources. Equipment yellow and dark diagonal bands identify moving components. The interior uses an open pitched roof above the rails and a clear view down to the shop floor. The lamp colour of the booth and the equipment fits the existing street-side signal boxes. Keep material strips wide enough to read from the chase camera.

A working yard carries the same brick and petrol paint to the weigh house. Keep channels for restored ochre plant, battered red oxide and dark green utility paint. Stowed forks sit at ground height with visible wear. Show rolled steel, steel banding, open skips and high-visibility corners. Keep the service lane and on-foot approach clear.

## Cornwall sound trail

The three cathedral spires, recessed doors and window tracery must read from the A39. Keep the front belfries by local x ±6.5 m and z +21.5 m. At Wheal South seat the axle at local x +5.8 m and z +1.6 m. The shaft turns at 0.92 rad/s. Each of the eight spoke passes triggers one mechanical sound.

The field recorder looks away from the operator along local −Z. Mount the microphone on a separate capsule pivot at (0, 1.44, 0) m above the tripod. Sweep it through ±65 degrees at both distances. The feet should sink 4 cm into the paving. Leave the 36 cm cream lettering strip clear of the controls.

## Regional references

* **Cornwall and Truro** — low, close-set terraces with rough warm-grey granite, limewashed render, dark pitched slate, stepping chimneys, pale lintels, bay shop windows, sea-green doors and painted fascia boards. Two or three storeys in Truro. A church spire can break the roofline. Keep the light on the headland and the Tide FM striped canopy legible.
* **Midlands** — terracotta red brick, blue engineering-brick courses, buff lintels, arched shopfronts, chimney pots and clay ridges. Milton Keynes is the exception. Give its H/V grid low, long commercial blocks, tinted reflective glazing, cream horizontal bands, covered entrances, trees and a few taller offices around the centre. Windows should read amber at night.
* **Northern England** — honey and soot-grey Yorkshire stone, sandstone surrounds, tightly spaced sash windows, dark slate and stepped gables. Sheffield's industrial yards add sawtooth roofs, red brick mill piers, tall repeated glazing, cranes and soot-stained stacks.
* **Scotland** — pale roughcast harling, contrasting corner stones, black-grey slate, dormers, deep reveals, narrow two-storey townhouses, white crofts and stone gables inland. Highland scenery should be visible between sparse buildings. Kessock-style crossing with paired pale legs, crossheads and taut cable fans framing the road.
* **Northern Ireland** — Belfast and Larne red brick terraces, white sash frames, black base courses, shop awnings and dock sheds. Add weathered metal, a warm yellow gantry silhouette and pale rendered rows where the coast opens up.
* **Orkney** — low, windswept flagstone and harled houses with grey or red sandstone, small porches, muted gable ends, steep slate roofs and stout chimneys. Keep long views over the barriers to the water.

## Blender handoff and game format

Author original models for Blender 5.1.2. The source for a group is one UTF-8 Python file with a single entry point `def create(a):`. Use math and local helpers. The studio runner supplies a Blender modelling adapter named a. It builds editable, named Blender mesh objects and material slots, applies bevels with Blender's mesh tools, and triangulates evaluated meshes for export. Keep authored pieces in metre coordinates in the **game axes** above. The adapter maps (x,y,z) to (x,−z,y) for Blender. The bake retains the part origin, named pivots, material channels and LOD. The runtime format is still the existing non-indexed triangle stream. Each Vertex is 32 bytes containing float3 position, packed short normal/AO, uchar4 colour and UInt32 material. The same buffer feeds raster and ray-tracing pipelines. The app has no Blender runtime dependency.

### Modelling adapter

All coordinates are plain numeric triples. Geometry is expressed in asset coordinates, even after selecting a moving part. All polygons use outward winding by the right hand rule. Use convex quads or triangles and avoid crossed or twisted surfaces. Use a.mesh for the important contours, profiles, cutouts and proportion changes. Build believable silhouettes at each detail level. Per-shape bevels below run in Blender, one segment by default. Apply them selectively. Avoid bevels on open faces, already profiled geometry or tiny details.

```python
def create(a):
    a.asset('name', 0)                    # begin a model at LOD 0 / 1 / 2, selects part 'body' at (0,0,0)
    a.part('body', (0,0,0))               # select a root-relative pivot
    a.mesh(verts, faces, colour, 'auto', bevel=0.0)  # faces is a list of index tuples, one solid or group
    a.face(points, colour, 'window')      # one ordered polygon, 3 or 4 points
    a.box(center, size, colour, 'trim', bevel=0.0) # size is full (width, height, depth)
    a.beam(start, end, width, colour, 'metal', depth=None) # rectangular beam
    a.tube(start, end, radius, colour, 'metal', sides=10, top=None, cap=True) # optional end radius top
```

Every shape colour is an integer 0xRRGGBB, or a string channel 'paint' for live body colour, 'paintDark', 'paintLight', 'skin', 'hair', 'coat', 'trousers', 'wall', 'stone', 'door', 'slate', 'trim' or 'accent'. Material defaults to 'matte' when omitted. Use 'auto' for painted bodywork, 'window' for glazing, 'metal' for reflective parts, 'rubber' for tyres, 'tail' for rear lamps, 'lamp' for headlamps, 'police' for strobes, 'office' for procedural multi-pane glass, 'stone' for masonry and 'roof' for slate. 'trim', 'mark', 'glow', 'lit', 'paint' and 'sign' are also legal. Use 'grass' only for tiny meadow plants that bend together in the wind. Use 'leaf' for larger foliage. Runtime switches for illumination and the live colour channels belong to the engine. Fixed details may use an integer colour with any of these materials. Put text in the delivery notes with its local position and dimensions for integration as a game label.

Deliver the requested file in art/Submissions. Do not edit engine, tests, builds, shaders, maps or other files. Do not run installers, network tools, other agents, builds or commits. I run Blender, integrate the export, render and test in-game.

## Coastal geology

Keep stacked beds and weathering visible as facets. Use a live palette for the strata. Granite can take more rounded fractured corners. Grey flagstone has deeply undercut layers and occasional red seams. Moss and grass caps stay sparse. Model at the water plane with the base buried 2–5 m, no foam geometry, closed meshes. A stack, a sea arch and a low skerry get two detail levels each. Triangle ceilings are 640 / 165, 1150 / 280 and 246 / 60 respectively. Use one origin at sea level at the centre of the footprint. The arch opens through local Z. Keep its two feet apart even at low detail. Use the Blender recipe and baked format above.

For the exposed cliff, use a separate wide abutment called `bluff`. The outward face is +Z in model coordinates. Allow 700 triangles near and 214 away. Ground is the waterline, with an embedded back and a ragged foot. A few layers of stone can taper away along the face of the abutment. Keep warm lichen to isolated small facets. Aim for less than one facet in fifty. The sea arch has an open, asymmetric vault with exposed hanging stones. Its lintel breaks into several interlocking irregular joints. No straight doorposts.

## Right-hand driving position

The driver's eye is the cabin origin. +X is the right door, +Y up and +Z ahead. Use UK instrument layouts with a large MPH dial. Keep the top of the binnacle below −132 mm from eye level and the forward view unobstructed. Shape the padded top, fascia, dashboard corners, column shroud, speaker grille, vents, centre stack and steering rim in real depth. Work in 3–12 mm chamfers and 2 mm relief on instruments. Give the wheel a circular cross-section with at least 36 segments round its principal curve. Leave the upper two thirds open for the dials. Keep the upper rim well below the projected horizon in the straight-on view.

Share fit across the road, sports, touring classic and commercial variations. Use the cabin palette sparingly. Padded ink #172129 and #253440, desaturated graphite #394650, warm dial markings #EDE7CC, brushed aluminium #91A29F, amber switches #E69132, red hazard button #D64C3B, mahogany #714433 and pale elm #BB8856 for the Kestrel. Real gaps around rocker switches and inset dials help. Match the exterior paint on a narrow strip, wheel index or a dash seam. No text baked into the mesh. Limit each interior to 5,800 triangles at its sole detail level. Each replaces the player exterior in the optional driver's view. Keep wheel and instrument motion independent. All units, coordinates and export conventions match the Blender workshop above.

The courier wears a dark navy driving glove with individually wrapped fingers, reinforced knuckles and a mustard tab. Model one right hand holding the steering rim at three o'clock. Its pivot is the rim centreline. Budget 2,400 triangles, one detail level. The engine mirrors it to the left rim and articulates the jacket separately. Match the scuffed cloth of the on-foot jacket and use a soft dark rubber palm. No logos.

## Door and seat trims

Keep the near seat and inner door trim in the same materials as the matching dashboard. Eight cars share four cabin styles. A single seat includes the visible headrest, bolster and front squab, with the hip joint at the origin. A separate inner door panel has the origin at the lower centre of the outer face, +X outboard, +Z towards the front hinge. Keep each under 520 triangles. Use visible piping, levers, fasteners and shallow bevels on plastic, metal or wood edges. No text, hinge, outside skin or glass in either model. They switch on only close to the camera.

## Working boats

Use the same salt-weathered enamel and rounded spray rails as the ferry on the smaller craft. The rigid inflatable has a steep V at the bow, a broader shallow V at the transom, inflated tubes and a raised working bow. Show the bite of the collar, tube textile panels, bands, grab ropes and tensioned handles. Form these from solid geometry. A 9–12 sided tube with occasional chamfered axial rings should keep the highlights. Let dark graphite #1E2C36 and faded orange #DB5729 carry the silhouette. Use the live paint channel for the hull trim, chalk #E8E7CF for the deckhouse and lamp yellow #F3C252 for safety details. Show the exposed black outboard on a separate pivot facing aft. The courier stands at the wheel.

One metre per unit, X starboard, Y up, Z forward. Place the origin at the centre of the waterline. Balance the craft as if afloat. A pointed prow and level rub rail help the player read its heading in silhouette. The 6.8 m launch has ceilings of 4,200 / 960 / 192 triangles. The open fishing boat gets 2,000 / 440. A can buoy gets 620 / 112. Repeat the primary deck and hull shapes across levels and let the small details drop out. Use our Blender workshop and the same baked format as the ferry.

Keep the launch screen as a single two-triangle `window` sheet in the `body` part at levels 0 and 1. Drop it with the console detail at level 2. The engine draws the pane in the transparent pass and traces its reflection from the glass surface. Keep the frame, dials and dashboard opaque.

## St Mary’s flower growers

Keep the Hugh Town stonework close to Cornwall's pale granite and limewashed cottages. The island freight crop is a paperwhite narcissus. Ivory six-point clusters #F6E9C1, daffodil and saffron cups #FFB52A, leaves #38735E and #728952. The grower's slatted crate is battered pine #AE7848 and pale spruce #D7B476 with two teal battens #28685F. It is small enough for one person to carry in both arms. Budget 2,300 triangles close and 400 at a distance, origin under the base, flowers facing up. The commercial glasshouse has a dwarf granite wall, many small greenish sloping panes, painted light ribs and at least one raised vent. The farm building sits at ground level with +Z towards the road. Preserve the ridge and silhouette at distance. Use 3,200 / 680 / 140 triangles for the three levels. Use the same Blender recipe conventions.

## Island air freight

The little high-wing twin is a flying delivery van. Use the same warm painted white, stripes in deep Atlantic blue #18485F and orange #EA6B32, dark rubber and smoked windscreen glass as the quay. One unit is one metre. The root is on the tarmac between the main wheels. Y is up, Z is forward, X is starboard. Give the cylindrical engines and cabin visibly bevelled cross sections. Wing leading edges need rounded highlights and the trailing edges a taper. Keep the tail and wheel spats recognisable on approach. Budget 5,500 / 1,100 / 230 triangles including both independently pivoted propellers. No airline insignia, manufacturer mark or text. Use the studio format above.

## Island counter

One small adaptable timber cabin with an open service hatch and a shallow covered porch facing +Z. Match the warm post aircraft white and sea blue, framed glazing, slate roof, amber work lamp and granite footing. Keep the bare timber worn at the hatch and the painted boards plain enough for an enamel sign. The root sits on the ground beneath the front counter, which the game provides. Use the normal Blender adapter and budget 3,100 / 680 / 116 triangles. No lettering on the geometry.

## Harbour fittings

A small floating pontoon with salt-grey planks #908A7B, navy steel #254453, mustard rub marks #E7A037 and chalk emergency fittings. Give the buoyancy tanks a strong silhouette and allow a little salt staining. The centre of the deck surface is the origin, with X out towards the boat, Z along the pier and Y vertical. The engine holds the deck at 0.93 m above still water. Allow 2,200 / 490 / 92 triangles at the three levels. A companion harbour light stands on an isolated concrete footing in the shallows. Use broad enamel paint bands, bevels on the lantern rim and cover, taper the steelwork and keep the ladder believable. Origin at the waterline. Allow 1,600 / 394 / 86. Use the same studio format.

## Sound watch

A repurposed island lifeboat house on pale granite footings, salt-white render #D7D5BC and blue-green double gates #175561 folded open. Pitch the slate roof steeply, break its silhouette with a glazed lookout and give the corners dressed quoins. Weathered pine rafters, timber rails, signal orange #E86336, dark frosted blue glass and navy painted hardware. Let the machinery inside feel carefully maintained. Use understated bevels on masonry, round shoulders on the roof vents. The origin is on the walkable floor beneath the ridge, +Z outside towards the sound. Use 5,200 / 1,250 / 260 triangles and the same three Blender levels.

## Coastal listening post

Two related instruments share a desaturated teal chassis #36655C, ivory Bakelite #E8DFC4, mustard hardware #EBAC32 and dark blue-grey joins #1C3546. Round the cases and build recessed glass panels with visible rims. The shore console is repurposed marine equipment on a weathered pine bench. Allow 3,400 / 670 triangles. The smaller remote hydrophone is a squat yellow float with a deep instrument keel, dark rub rail, greenish receiver and protective hoop. Budget 1,520 / 330 triangles. Waterline origin for float, ground for bench, front faces +Z. Same Blender adapter.

## Atlantic gardens

Use island greens distinct from moorland. Stiff sage and olive leaves #73945E, #466F49 with sunlit tips #9EB16A, dark folded bases #334B36. Papery apricot bark and brown stem skirts. Warm granite walls with silvery lichen. Broken groups of blue-violet agapanthus on strong stems, #6478B6 and #8D9ED5. Clump origins below the centre of the root ball, ground at zero. A wind-blown cabbage tree gets 1,180 / 310 / 86 triangles. A clump of flowers gets 440 / 94. A fan of New Zealand flax gets 260 / 64. Use solid, two-sided leaves with folds and preserve gaps in each canopy. Same adapter and axes.

## Cornish high streets

Let the existing granite and colour-washed homes form the quieter part of the street. Signs belong to actual shopfronts. Give the shops a rhythm of painted pilasters, weatherboards, warm wood, bottle glass and glazed recessed doors. Use a narrow dark-green or oxblood fascia, crisp pale trim, tiny touches of brass and clear gaps under awnings. Build in depth so the passing camera sees the display move against the back of each window. Keep pavement level with the origin and never add solid geometry at head height over a footpath. Canvas can use faded stripes, a weighted wooden front bar and a scalloped valance. The hand-painted hanging sign should be readable side-on from a car. Include the backs and bracing.

For the first shop kit allow 2,600 / 530 triangles for the greengrocer display, 1,150 / 250 for the canvas awning and 1,050 / 245 for the projecting sign. Use Y up, Z towards the pavement, ground at zero, the standard Blender adapter and the town palette roles. Apertures are hollow. Keep the glass line near the rear of a display so the goods remain visible through both day and night lighting.

## High street flowers

Cornish towns maintain hanging baskets, tubs and tiny gardens in the spaces between terraces. Warm geranium red #E8463F, cream #F9E8BE, blue lobelia #7064AE, cerise #CD3F6F and daisy yellow #ECA830. Use little clusters of intense colour in a larger volume of dark ivy #264F36 and fresh yellow-green leaves #80924E. The flowers should still show at 30 m. Choose a dark green cast planter with a lip and worn gilded bead. A hanging basket gets 780 / 180 triangles. The pavement tub gets 1,100 / 245 and the window box planting gets 430 / 105. Same Blender handoff as the other street furniture. Keep the masses asymmetric, include the backs, allow the odd frond to hang low or stand out.

## Coinage Market

A low Cornish butter market a few metres up the road from Pear & Pip. Warm granite and ochre quoins, a pale tablet and a clock set into a gable. The light roof sits on exposed riveted trusses with curved spandrels, deep teal iron columns, weathered green ridge vents and dark graphite slates. Upper panes are blue-green with a touch of warm light inside at night. Give the open archways true reveals. Keep the inside bright, floor continuous and the approaching driver's view of the cathedral intact.

Budget 7,400 / 1,780 / 380 triangles for the market hall shell, including the inside facing surfaces. Same axes, ground and export as the street kit. The origin is under the middle of the floor. The roof and carvings can stand out from the walls by 320 mm above head height. Reserve the central axis as a long sight line.

## Inside Coinage

A local record fair shares the floor with established stalls selling watches, pasties and cut flowers. Heavy counters, folding timber supports, taped cardboard and felt. Weathered timber edges pick up honey #c39051. White lettering will sit over oxblood #873929, deep teal #145355 or navy #213954 paint. Vinyl sleeves use small bold blocks of magenta, electric blue and warm saffron. Locals run the market. Keep a clear sightline to the person behind the scales or turntable.

Use the usual metre-scale Blender export. The origin is on the floor under the centre of the counter. Front is positive Z, customers buy from that side. Each counter gets a legible silhouette when seen from a metre away, a narrow horizontal sign with no painted lettering, its own detail at hand height and a distinct way to display the goods. 3,000 / 550 triangles for a record dealer or clockmaker. 2,200 / 450 per food or flower counter. Two detail levels per trader.

## Market back bars

Leave the sightline over each trader's shoulders open enough to frame a face. Lit stock on the shelves should draw the eye towards a different corner of the hall each time. Reuse each trader's accent in the edging. Back bars are set against the side walls with the local origin at centre of footprint on the floor, stock facing +Z. Keep all fixtures within 3.84 m by 0.46 m by 2.65 m. Allow 1,900 / 350 triangles per back bar at the two detail levels. Model sleeves, instruments and old wood in broad areas of colour. Avoid fine parallel lines that crawl from the doorway.

## North Kessock

The sea-facing village below the A9 has one or two storeys of white harling, pitched blue-black slate roofs, rain-dark stone plinths and colourful storm doors. Sheltered entry porches, a bay with views along the firth, two dormers and a little net store give variety along the shore. Use shared walls, chimney stacks and irregular service yards to keep a tight profile. Lime #E1DBC6 and faded dusty blue #ABC1C2 catch low sunlight. Door colours include #14606A teal, #923C2E red and #C78133 ochre. Stripped timber and galvanised corrugated metal are appropriate on working buildings.

One metre per unit, positive Z faces the waterfront. Centre the origin under the footprint at pavement height. Continue foundation stone to −1.2 m. Keep eaves, porches, steps and hardware within 0.45 m of the stated footprint unless specified. Standard Blender handoff. Shore cottage 1,460 / 335 / 64 triangles. Ferry inn 2,100 / 475 / 98. Net loft 1,050 / 240 / 56. Readable rooflines and warm, occasional windows at dusk matter more than extra furniture.

## The creel boat

Work boats on the firth are broad, round and dark below the painted sheer, with high protective bows, a solid contrasting wheelhouse and a working deck aft. Use an ivory bridge, reflective black-green wheelhouse windows, a heavy charcoal gunwale, buff rails and a few flashes of blaze orange. The paint channel varies per boat. Use the established Blender export with the origin at the waterline amidships and positive Z towards the bow. The fishing boat gets 3,650 / 790 / 140 triangles, with a recognisable bow, cabin and mast at all three levels.

## The working quay

Set the Scottish harbour props on paving with each pivot at ground centre and the most interesting side towards +Z. Keep a strip 1.2 m deep for the gear. The two clear footways run on either side. Use sun-bleached rope #D8BA80, dark green net #1D5347, rust #98432B, zinc #7C8989, warm white #DFDCCF and isolated signal orange #EC582B. Give moving silhouettes a separate pivot and name. Static clusters each have one body. Real-world thickness can be increased to 26–48 mm for the important rope and metal strokes.

| Item | Width × height × depth in metres | Near / mid triangles |
| --- | --- | --- |
| Pair of rounded pots and marker buoys | 2.06 × 1.17 × 1.10 | 1,030 / 184 |
| Fish boxes and ice | 1.76 × 1.26 × 1.04 | 740 / 140 |
| Safety ring with its own post | 0.95 × 1.87 × 0.34 | 640 / 110 |
| Net drying frame | 2.26 × 1.94 × 0.94 | 1,850 / 270 |

Use handmade proportions. Keep the working ends distinct from the gear stores. The safety ring has a genuine opening. Keep the net visibly open between the main cords. No national flags, lettering or copied branding.

## The Old Ferry public bar

Retain the white harled frontage, slate roof, front corner bay and teal hanging sign. The inn stands on the south-facing shore of the firth. The public room sits immediately inside the north wall of the street. The building stays in metres with the origin on the paving at the centre of the footprint. Local +Z points to the water and +X is the right-hand end seen from the street. The ground floor opens at centre front.

The public bar should feel like a snug coastal inn that grew out of two stone cottages. Low charcoal oak beams, cream plaster #EADBBD, bottle-green matchboarding #1C4840, red-brown linoleum #9A5947 or dark plank floor, dark scuffed wood #643D2B and caramel #A96935 for visible timber. Inside doors, brass fittings and warm shades should catch light. Window frames have a 50–90 mm stroke, panel mouldings 25–55 mm. Keep a 1.9 m opening through the outside wall and a central clear aisle. Retain exterior walls 14 m by 8.4 m. Minimum clear height under beams 2.56 m. Aim for 2,600–4,000 triangles for the whole building, 550 at medium distance and under 100 on the skyline. Interior furnishings are separate.

### Inn furnishings

Use the colours, wear and bevels from the room. Local +Z points to the customer. Ground pivots sit on the top of the planks. Yellow brass, wood grain, half-full glass, warm upholstery, turned posts, carved relief and vignette props can catch the light. Put character-level colour variation into real objects with handles, switches and knobs. Use bottle silhouettes, cream labels, engraved brass taps and soft folded edges. Aim for a lived-in room with negative space between clusters, clear sightlines and an uncluttered bar counter. No real alcohol branding. No custom decals.

| Asset | Metres, width × height × depth | Near / mid triangles |
| --- | --- | --- |
| Hand pumps, counter and gantry as one assembly | 5.36 × 2.56 × 2.45 | 3,400 / 480 |
| Cushioned bench, table, little stool | 3.28 × 1.37 × 1.88 | 1,450 / 264 |
| Green glass hanging light with brass shade | 0.58 × 0.48 × 0.58 | 440 / 84 |
| Open walnut dart cabinet | 1.62 × 1.08 × 0.17 | 680 / 122 |

Cabinet pivot is centre back and fixture pivot is centre of the top rose. The engine draws the dartboard and score. All pieces on one body each.

### Ferry memorabilia

Use a small amount of local maritime history to break up the blank wall above the wainscot. Timber and brass with blue-black sea chart ink, one broad band of faded orange, warm cream lettering, green and ivory glass. A framed 3D relief should hold up when viewed down the wall. Plaques and framed studies have a centre-back pivot with Z increasing into the room. The dart is in metres at true scale and points along +Z, its origin at the tip. The moving dart needs an identifiable silhouette at arm’s length. An exposed brass barrel, dark nickel shaft and folded flights with contrasting edges are readable at speed.

| Object | Near / mid triangles |
| --- | --- |
| Framed ferry half-model | 1,200 / 220 |
| Timber ship’s wheel and brass hub | 920 / 146 |
| Framed timetable with engine-supplied lettering | 350 / 76 |
| Turned bar stool | 480 / 104 |
| Brass dart and two crossing flights | 390 / 84 |

## Close portraits

At conversation distance, keep the same graphic headwear, shape of haircut, clothing and colours as the existing walking rigs. Sculpt a new, more expressive head with soft planes for each. Make them read as five different adults. No likenesses. Use an understated, friendly character style. Give cheeks volume, sculpt brow, nose, lids and a tapered jaw, and lightly exaggerate the readable almond eyes. Aim for the scale of an illustrated travel poster. Tiny black boxes stuck to a plane read poorly in this light. Allow 1,500 triangles per near head with its hat and hair. A sixth head for Isla can go to 1,720. Existing head meshes take over at distance. No separate low version.

Same Blender recipe format, Y up, +Z nose, metres. Parts `head`, `eyes` and `closed` all pivot about the atlas joint at (0, 1.50, −0.005). Include ears, hats, brows, hair, mouth and cheeks in the head. Open eye markings, whites, irises and upper lid lines go together in eyes. Put the lowered lashes alone in closed. The skin under each eye is solid. Install the colour channels skin, hair, accent and optional wall (warm mid shadow of skin), stone (muted lip), trim (light facet of hair) on dull surfaces. Silhouette and planes come first, fine details next. Keep 1.6–2.8 mm of separation on raised linework to avoid flicker and sinks.

## The Caledonian woods

Work in silhouette with warm Scots pine bark #9B563C, cool Scots needles #244E47, blue shadows #163B3C, birch silver #E2DABF and young leaves #90A647. Keep canopy gaps above the tracks. Let an occasional crooked trunk and sprays of foliage break the horizon. Their cast shadows should read as canopies. A dark underskirt and one paler surface should carry through every level. No flat cutouts or crossed planes. The engine groups saplings and varies height, exposure and palette on the hill.

All trees have their origin on the slope at the trunk, with one metre per unit, Y up, a reference height of 10 m and bare roots down to −0.92 m. Keep the same total height and the same dominant branch across all three Blender levels. One body. Use stone for bark, door for shaded leaves, wall for the mass and trim for the skylit top. Use accent sparingly for amber pine bark, catkins, silver highlights or rowan berries. Live colour channels, matte bark and leaf foliage. Budget in triangles.

| Tree | Close | Medium | Distance |
| --- | ---: | ---: | ---: |
| Old Scots pine | 470 | 104 | 24 |
| Larch | 362 | 76 | 18 |
| Silver birch | 362 | 86 | 20 |
| Rowan | 344 | 78 | 20 |

## Rear elevations

Use the street kit, existing metres, axes, footprint, front and plinth on each original model. At close and medium detail houses, pubs and shops have inhabited backs. Give each home a kitchen light, a way out if space permits, and an upper sash per inhabited storey. Let the position of the eaves, stacks and party walls guide these. Coal, peat, granite, warm brick, sandstone or limework should be apparent out back. Keep service doors dark but colourful and use the room window channel on glass. Cast iron or painted wood downpipes, woodwork a few inches proud, individual sills and small drain hoods have visible depth. No labels, yards or garden furniture in the footprint mesh.

Reuse the palette and the existing front exactly. Relative budget over the previous pack in triangles per lot, close +196, medium +46 and no extra distant triangles. Stay inside the rear wall except for 24 cm of trim or pipework. Keep the sill and leading edge in front of each pane, each pane at least 30 mm in front of the back wall, at least 15 mm between trim depths. End openings and doors have to clear the adjacent downpipes, side bays, shop fascia and porch. Keep the old recipe entry point and export pipeline.

## Milton Keynes, under the arcades

Ground-level retail should sit low under the dark anodised piers of the three-floor grid module. Rounded corners in kettle cream #F1DFBF, petrol enamel #115866, muted coral #C54E43 or the existing office aluminium #2B3238 suit the 1970s grid. Give each business its own shape and a narrow luminous surface. The display behind the glass must feel deeper and warmer than the street, even in the daytime. At night let shop light catch the underside of the concrete slab. Very few elements use glow. Most of the light comes from the engine.

Each retail insert faces +Z, origin on the floor against the rear of a display. One unit per metre, one static body, centred across the bay. Width 5.70 m, height 2.55 m, depth 1.45 m. Bottom at 0 and back at 0. Beside the shop, the arcade columns sit another 0.20 m ahead. The window itself is absent, the renderer fits a real transparent pane inside the rim at Z 1.365. Leave a 5.40 m × 1.70 m opening (X ±2.70, Y 0.44 to 2.14). Narrow supports and window jambs can cross the glass, stock and furniture end at Z 1.29. Baseboard and fascia extend out to 1.44. The sign strip is at (0,2.35,1.44) facing +Z. Leave X ±2.47 and Y 2.23 to 2.47 unmarked for the permanent illuminated store name. Fixed colours on stock are fine. Frame door, reveal trim, countertop stone, plinth slate and wall background can use the live channels. Keep the sign background dark and opaque, independent of live colours.

One close and one mid-distance mesh, retain glowing edges and a bold display shape at middle distance. Up to 860 / 136 triangles per display, 1200 / 148 on a bicycle display. No far mesh. Same Blender pipeline, no detached parts or open backs directly visible through a front aperture.

## V6 projecting signs

Three double-sided signs identify the traders as drivers approach the roundabout. Period shapes and colour, with a little late-night theatre. No text. Keep the bracket blackened steel #242F3A with brass fasteners, enamel edges and a glint on the dark edge of the drum. Shape neon or backlit faces with solid colours on glow and lit. Let the emblem, not the whole sign, do most of the emitting. The shapes should still read across a lane in the rain. Aim for a 40 to 70 mm bead of light. Reuse the warm cream, ink, petrol and coral from the displays. One fixed Blender body per sign with a near and middle model. 750 / 112 triangles apiece.

The wall plane is X = 0. The wall plate starts there, middle at Y = 0, Z = 0. The sign projects towards positive X, out over the pavement. A driver looking at the positive Z face must see a matching emblem to a driver looking at negative Z. Outer bounds X = 0 to 2.05 m, Y = ±0.92 m, Z = ±0.19 m. Aim for a very distinct silhouette ~1.55 m across. A simple support with two attachment points should clear the artwork. Same pack format, axes and export as before.

## Street planting

The civic streets on the H and V grid are lined with upright hornbeams and clipped small-leaved limes. Their upper branches break into off-centre rounded tiers of leaves. Clear trunk to at least 2.85 m. A hint of lime on the crown, general green middle and cool green on the underside. Natural silhouettes with some air between the lobes. The leaf tips nearest the street should catch even a thin band of sun from behind. Keep big shapes at distance and use leaf material, never transparent cards. Use the same live channels as the A9 trees for bark, leaf and fine growth. No roots in a pavement except the narrow submerged continuation of the trunk.

* Trees are 7.00 m high, trunk on the origin, standard axes and solid body. Trunk continues to -0.32 m. The first 2 m are almost vertical and 0.12 to 0.18 m diameter. Radius at most 1.15 m for the hornbeam and 1.66 m for the lime, across all rotations. Budget 760 / 182 / 45 triangles, including the tips.
* The tree guard is separate, dark iron #173436 with blackened brass rims and four struts. A square grating at foot level spans 1.01 m in X and Z. Keep the open diameter above ground over 0.28 m, guard radius <= 0.265 m, top +/- 1.25 m high. Origin at street grade in the centre. Sink outer edging to -0.085 m and bring grating to Y +0.023 m. Budget 480 / 110 triangles. Signed Blender handoff as for furniture.

## Domestic yards

Carry the grit, slate, granite and red brick palette into everyday objects. Use a British wheelie bin with rounded lid flanges, a short two-level pack of cut firewood, a pair of tired terracotta herb pots, and a folding metal clothes airer. These are metre-scale foreground objects. Pick out a few narrow edges or seams in a lighter shade for wear. Allow 10 to 30 mm on major bevels. The plants should have leaf masses with occasional bright individual stems. For washing use folded solids with a little sag and room between the layers. No lettering or brands. Same Blender format, +Y up, +Z towards the viewer, root at the centre of the ground footprint. One body for each. At ground contact extend feet, wheel treads or pot base down to -0.04 m. Maxima include projecting handles and hanging cloth.

| Model | Overall envelope in metres, width × height × depth | Close / middle triangles |
| --- | --- | --- |
| wheelie | 0.63 × 1.16 × 0.79 | 334 / 74 |
| logshed | 1.49 × 1.38 × 0.71 | 520 / 98 |
| herbpair | 1.03 × 0.83 × 0.61 | 496 / 80 |
| airer | 1.66 × 1.26 × 0.78 | 420 / 94 |

Keep the bin and rack feet near the edges of the footprint, and keep the whole back and sides present. Avoid very flat open cloth planes. Stock materials on one or two broad elements will vary by house. No distant version. No slab, house, fence or ground.

## Freehub • Plover utility bicycle

An original working courier cycle for Milton Keynes. Use a slim enamelled diamond frame, dark rubber tyres, brushed rims, a few pale spokes reading clearly through the wheel, an angled seat tube, a small rear rack with one scuffed messenger pannier and a single white lamp and red tail reflector. Include a saddle with a rolled lip and chunky grips, bell and levers. No rider, stand, decals or branding on the mesh. The engine attaches the courier to the contact points. The rider wears their usual mustard waterproof. Use live paint for the main tubes, accent for pannier flaps and a high visibility patch, chrome #AABBC1, black #1B2631, poppy #BD402F, faded cream #F3E4BF. Allow 3 to 8 mm bevels. Flat handlebar, comfortable hybrid riding position. Same Blender and BTM workflow. +Z forward, +X rider's right. Root between the two wheel contacts. Maximum outer width 0.72 m and length 1.78 m, height 1.21 m. All points in metres.

`plover` uses two levels with **4,200 / 1,240** triangles. Both have exactly seven named parts. Geometry is authored in the neutral pose in absolute asset coordinates, and the engine moves parts around the following pivots.

| Part | Root-relative pivot | Contact |
| --- | --- | --- |
| body | (0, 0, 0) | Saddle top at (0, 0.88, −0.245), narrow nose towards +Z. Fixed rear rack and pannier. |
| wheelB | (0, 0.345, −0.535) | Rear wheel turns about X. |
| wheelF | (0, 0.345, 0.535) | Front wheel turns about X after steering. Radius of both tyres exactly 0.345. |
| fork | (0, 0.345, 0.535) | Fork, handlebar, stem, grips, bell, levers and headlamp steer together about Y. Grip centres (±0.275, 1.115, 0.425), grip axis X. |
| crank | (0, 0.310, −0.110) | Chainring, axle and both arms, radius 0.16. Right pedal starts forwards, left aft. |
| pedalR | (0.125, 0.310, 0.050) | Horizontal pedal. Contact 0.012 m above axle. |
| pedalL | (−0.125, 0.310, −0.270) | Horizontal pedal. Contact 0.012 m above axle. |

Leave air between tyres and frame. The rotating fork goes up to 32 degrees in either direction. The frame has a short fixed sleeve meeting the handlebar stem on the steering axis. The pedals remain level while the arms turn. Keep rack and pannier aft of the heels with the leading edge behind Z −0.47 and top below Y 0.80. Leave space for a kickstand added by the engine. Prioritise actual circular holes, clean side views, and contact at saddle, axle, grips and pedals.

## Freehub • rider kit

Take the navy, teal, ember and salt-white on the lead's cap into the safety kit. The mustard jacket, animated face, satchel and red trainers stay. A short cap peak can show under a vented helmet. Keep the top light and the underside dark. Include the rear silhouette, an adjustment wheel, straps either side of the ears and a warm reflective patch at the back. Leave the eyes clear in the wet. Full-finger dark riding mitts follow the rubber grip, with thumb tucked round underneath, knuckles, finger seams and a piped cuff. Use a few teal panels to read in the shadows. Give it the same level of finish as the steering gloves. Standalone Blender to BTM, one close-only level each for one rider. Panels can use 2–5 mm chamfers.

* `cyclelid` up to 900 triangles, one `head` with neck pivot (0, 1.50, −0.005), geometry in `portraitlead` metres. Fits over the crown of the courier's cap (leave the cap itself in place). No face, eyes or hair. Aim for about 0.225 × 0.18 × 0.28 m outside the straps.
* `cyclegrip` up to 720 triangles, one `body` pivot (0, 0, 0). Only the right hand. The engine mirrors it in X for the left. Pivot on a radius 0.017 m grip along X centred at (0, 0, 0), ending at X ±0.060, fingers across +Y, down +Z and back under, index at −X and little finger at +X. Local +Z is forwards. Give the thumb and index room at the brake lever (Y −0.015, Z +0.045). A cuff centred (0, 0.015, −0.092), outer radius 0.037, faces −Z and extends to Z −0.11 where the mustard sleeve inserts. Cover the whole wrist to that depth. The engine tips the glove around the handlebar as the elbow moves.

## The long cut • outdoor picture house

A volunteer film club rigs up its archive in a Milton Keynes courtyard. An old cream and petrol-green portable projector on a wooden flight case, warm chrome, leather corners, chunky Bakelite dials, a scuffed mustard rack and two open five-spoke reels. The screen stands on a temporary aluminium frame with two outriggers and low ballast boxes, dark drape above and below, scallops of scarlet canvas down the sides. Keep the silhouette broad, the screen clean and the reel holes readable at night. Poppy #C64030, petrol #165762, parchment #F0DCB1, ink #192737, brushed alloy #AABBC1. Bevels 3–8 mm on the projector and 20–40 mm on the frame. Metres, Y up, Blender to BTM, no text or logos. Both models face the audience at +Z. The projector throws light towards −Z. 'body' always has the origin at zero.

| Model | Triangles near / middle | Measurements |
| --- | --- | --- |
| `picturehouse` | 1,560 / 440 | One body, origin centre at ground. Width up to 7.9 m, depth at feet 2.28 m, height 5.8 m. Flat blank canvas at Z 0 in X ±3.20 m and Y 1.50 to 5.10. Nothing crosses this area. The engine draws the 16:9 moving picture just in front. Can use a 25 mm dark surround. Backside still visible. |
| `lantern` | 2,020 / 580 | Origin centre at ground. Width up to 1.14 m, depth 1.36 m, case top 0.94 m, total height below 1.98 m. Three parts at both levels. Body fixed, lens centre (0, 1.29, −0.44). Vertical reel discs turn around X, mounted outside the machine on the right. `feed` pivot (+0.228, 1.70, +0.247), `take` pivot (+0.228, 1.70, −0.247). Radius 0.217 m each. Leave the moving parts clear. Switches and speed dial visible from +X and +Z. |
| `filmcan` | 376 / 108 | One body, origin at base, horizontal lidded tin with offset paper label, clasp and handle. Diameter 0.308, height up to 0.09 m. Live paint on the lid, accent on the label. This rides flat on the Plover rack. |

## Milton Keynes • film society redways

Wayfinding and deliveries for the city cycle paths. A pocket of mid-century enamel and pressed steel in the orthogonal grid. The red asphalt and white symbols come from the engine. Parchment, aluminium, navy rubber, petrol and poppy as in The long cut. Pressure-worn 6 to 14 mm bevels on metal, 24 to 40 mm on a hood. Model in metres facing +Z, foot-centred. Use the usual Blender and BTM workflow. Provide the backs, avoid text and do not add kerbs or planting.

| Model | Triangles near / middle | Measurements |
| --- | --- | --- |
| `rushbox` | 1,260 / 360 | Free-standing archive locker with shutter in the top half, four smaller drawers below, enquiry bell and a shallow pressed steel canopy. Maximum 1.84 wide × 2.25 high × 1.0 deep. One body at zero, one flat `shutter` pivot (0, 1.01, 0.392). The opening in the cabinet X ±0.384, Y 1.01–1.545 with room for the tin at (0, 1.012, 0.121). The shutter rises 0.533 m vertically to stow inside the upper fascia. Keep that path clear, hiding the parked shutter. Leave a plain illuminated fascia facing +Z above, centred at Y 1.863, x ±0.70 and flush Z 0.448, for the name. Live paint on the body varies by collection, accent on stripes. |
| `reelpost` | 500 / 126 | One body at zero. Slim brushed waypost for a shared cycle path. A disc with a readable simplified cream, spoke-free bicycle emblem on petrol and two little reflective bands around the post. One thin rectangular route blade underneath, face at Z 0.078, X ±0.51 and Y 1.47 to 1.717, dark and blank for the engine. Width up to 1.10 m, height up to 2.54 m, depth up to 0.24 m. |
| `sheffieldrack` | 232 / 76 | One galvanised inverted U stand with round ends and poppy tape on one corner. Single body at zero. Width 0.93, height 0.825 and depth 0.16 m including the two plate feet. Open in the middle, tube radius 0.027 m. |
| `clubseat` | 350 / 92 | One folding chair with cream or petrol piping and striped canvas back, two crossed folding side legs and a slightly reclined back. Single body at zero. Width 0.56, height 0.94 and depth 0.65 m. Seat surface Y 0.443. Live paint on canvas. It will face the film screen. |

## Milton Keynes • courtyard garden

The film club uses a public square lined by limes and a small volunteer garden. Mid-century mushroom lamps, pearl white opal glass, dark green stems with an occasional warm brass sleeve. The planters have board-marked concrete sides and a low river of lavender with a few bright gold flowers. Use the same cream and teal as the archive shutters. Cues include pressed steel, a radial lip holding the diffuser in place, an aggregate bevel on the edge of the trough. Metres, Blender to BTM, origin centred on the feet, single body each.

| Model | Triangles near / middle | Measurements |
| --- | --- | --- |
| `courtlamp` | 580 / 132 | Four metre column, base 0.186 m across, centred stem about 0.085 m diameter. Metal mushroom reflector up to 0.87 m wide. A warm diffuser on the underside at Y 3.64 to 3.84 m with visible lamp material and a thin dark lip. Tiny service door, fastening detail at the foot, 3–8 mm bevels. A festoon wire will meet the stem at Y 3.45 m. |
| `courtbed` | 1,120 / 224 | Trough up to 2.70 × 1.14 m on X and Z, total height including the plants 1.23 m. About 0.53 m of that is the trough, with two stubby feet and drainage slots. Bevel 25–38 mm. An irregular bed of stiff narrow leaves and flowering spikes. Paint channel varies the flowers. |

## Milton Keynes • city arts trail

For the blank service walls of the grid. The plan has ground level at Y 0 and an uninterrupted wall to Y 3. An extra 0.59 m above that is available where a picture needs it. All three panels lie against Z 0 and face +Z, with up to 0.09 m of relief. Use real thickness, crisp corners on steel and chamfered sills. Origin is the bottom centre on the facade. The rear face, embedded against the wall, is not seen. Single body, close and middle Blender to BTM. Keep everything in X ±4.8 m. Ground outside can fall to Y −0.42. A sill or base meets the wall there. Keep any door at least two metres tall.

| Model | Triangles near / middle | Measurements |
| --- | --- | --- |
| `lanternegress` | 448 / 124 | Service lobby with glazed double doors and push bars, charcoal laminated mullions, fluted spandrel panels and clerestory above, two brass wall lights. Window glass uses office. Door and trim live. Width 8.8 m, top Y 2.98. |
| `lightmosaic` | 496 / 144 | A commissioned mid-century enamel mural on separate dark backing, X ±4.76 m and Y 0.37 to 3.46. Broken suns and sea foam, a tiny red fishing boat with a lifebuoy following the lighthouse beam against teal waves. Cream, poppy, indigo and brass. Make it read beautifully from 10 m. |
| `railfrieze` | 496 / 144 | Same envelope as the mural, using a different scheme. Three sweeping viaduct arches with a streamlined midnight express, yellow square lights, rich blue headland, pale moon and sparks. Dark teal, midnight, vermilion, amber, sea salt. |

The picture panels are hung across the path from each other. They each tell a very short story from one of the projected shorts. Layer pieces carefully with at least 3 mm separation. No lettering.

## Milton Keynes • spring along the redways

Plant a few small gardens on the office side of the redway, interrupting the long green verges. Set in late spring, apple white, shell pink, brass, fresh greens and the copper tips of the previous year's growth. Use the layered silhouettes from the existing woodland, open enough to see the layers in the sun. One small island of planting should feel tended. Resist a row of identical bushes. Metres, Blender to BTM as above. Ground-centred single body at zero per model. No textures or cards. Ground may slope 4 cm across a metre.

| Model | Triangles near / middle | Measurements |
| --- | --- | --- |
| `maytree` | 1,080 / 258 | A young ornamental crab apple in blossom, a charcoal forked trunk with a few short shoots, varied spread of irregular upward branches, light green leaf and clusters of warm pink-white buds. Leave negative space between sprays and enough green to read as a tree. Live paint on some blossom. Y −0.18 to 4.75 m. One roughly 0.17 m diameter trunk to Y 1.48 m, flaring from Y 0.22 down, no substantial branch or leaf out beyond 0.25 m below Y 2.1. Crown radius ≤2.24 m. |
| `hebe` | 556 / 96 | Soft, shallow ribbon of three overlapping shrubs in dark garden loam. Ends fray into individual leaf tips and a few flower spikes. Viewed from all sides. Vary the lime and bronze tips with the accent channel. Ground envelope 3.26 m wide × 1.07 m deep × 0.79 m high. Soil edge from Y −0.14 to 0.046. Ground-facing soil bevel 40 mm at top. |

Use these just for the film club quarter. No containers, pots or decorative fences. A branch should be at least the thickness of a finger. Keep borders clear of both murals.

## Wayfinding • county boundaries and motorway structures

A driver on the trunk route should see where in Britain they are, which way the next junction turns and how the route number changes. Use original designs for real-world inspired hardware. The engine lays out diagrams, distance figures, county motifs and type. Use brushed and rolled zinc with a darker underside, a subdued skeletal rear face with clamped channels, ivory borders on the front and a dark powder-coated rear return. Primary green 0x095241, motorway blue 0x174c80, regional welcome boards 0x233b4c. Put the main face on the live `paint` channel and `sign` material. Use 7–20 mm raised returns, rounded corners with a clear white inset keyline at the perimeter. Keep the usable field uninterrupted with the front plane at local Z 0.120 m. No text or logos.

One Blender body at the centre of the span on the road surface, feet sunk to Y −1.4, +Z faces the approaching driver. These are upright even on a grade. Two distance levels per asset. Match the mounting coordinates at both levels. Keep braces behind the plane and standing headroom underneath.

| Model | Triangles near / middle | Measurements |
| --- | --- | --- |
| `routeboard` | 540 / 146 | Rounded aluminium panel 5.80 m wide, Y 2.15 to 5.15. Uninterrupted field X ±2.73, Y 2.32 to 4.98. Two grey tubular supports at X ±1.89 and Z −0.16 with radius 0.072. Return corners about 0.19 m radius. Keep within X ±2.90 and Z −0.41 to 0.12. |
| `skygantry` | 1,560 / 400 | A genuine portal truss spanning a dual carriageway, clearance from Y 0 to 5.35. Columns X ±10.36, Z −0.28, each up to 0.44 in X and 0.67 in Z. One motorway sign centred above the road with field X ±5.69 and Y 5.6 to 8.47. Panel width 11.80, Y 5.4 to 8.67. Keep the whole truss within X ±10.73 and Z −1.12 to 0.12. Include a hint of ladder, diagonal lattice and maintenance walk behind the panel. |
| `countyplate` | 430 / 130 | A distinctive smaller welcome sign in folded steel, a very gently arched top with highest point at Y 3.63 and corners at Y 3.36. Width 4.44 m and bottom at Y 1.25. Field X ±2.01, Y 1.43 to 3.17. Two posts X ±1.44, Z −0.16, radius 0.071, an ochre sleeve on each. Keep within X ±2.22 and Z −0.41 to 0.12. |

Make the near and middle faces line up, including the top and bottom bounds. Apply flat `metal` to the back of every sign. Aim for readable proportions and silhouettes in both directions with believable fastenings at walking distance.

## Wayfinding • urban cantilever

Use a single pole and cantilever to carry a green junction diagram over the edge of the near lane on tightly built-up streets. It replaces equipment on the opposite pavement for a driver whose windscreen pillar masks the view. Match `routeboard` in Wayfinding exactly, moved up by 3.25 m. Rounded panel 5.80 m wide, Y 5.40 to 8.40, all front faces in Z 0.120, uninterrupted field X ±2.73, Y 5.57 to 8.23, live `paint` as before. The origin remains below the middle of the panel, +Z faces approaching traffic. Metres, one `body` at zero, same Blender and BTM process.

For `kerbspan`, allow 792 triangles near and 220 middle. Zinc octagonal or round pole at local X +2.42 and Z −0.32 m. Solid from Y −1.4 to at least 7.80 m, radius 0.14–0.16 at the base. Maximum foundation width and depth 0.41. Include a small foot, a dark ochre band at 0.55 m, two heavy arms projecting off the back of the pole and bracing the load to the far edge, and the feel of a replaceable panel bolted to a rolled section. Nothing outside the pole footprint below 5.37. Envelope X ±2.90, Z −0.79 to 0.12. Do not obscure the face, change the near and middle silhouette, or include roads, lights or lettering.

## Steel Valley • the Wren 24

An original British low-entry single deck midibus. Two axles, short turning circle, cut-away wheel openings, big curved front glass over a cheerful rounded nose, a deep destination blind, an upright rear with believable cooling grilles and an asymmetric entrance beside the driver. Sheffield commuters must recognise it from the shelter, from the saddle and from the wheel of a small car. Give the rear a good silhouette and a repeating lantern motif. Keep a clean graphic shape at speed. Use a wide middle band of warm ivory #f2deb3, petrol blue #134851 lower skirt, a playful rising diagonal flash in live `paint` (default marigold #f9ae33), charcoal reveals and tinted glass. No logos. The game sets route numbers, names and number plates.

Use metres, +Z forward and +X the UK driver side. Origin is the ground point under the centre of the body. Overall length 7.36 m, ends Z ±3.68. Body X ±1.154 m, excluding mirror arms to ±1.326. Y 3.155 m to the top of the roof equipment. Wheel centres X ±1.003, Y 0.401, Z +1.341 and −2.172 m, radius 0.401, tyre width 0.228. The two axles must steer and spin by the standard pivots. Keep an uninterrupted dark wheel well. Chamfered corners, roof radii, rounded arch returns, slightly inset window seals, a few crisp panel seams, repeat lamps, rear heat management and an accessible bell rail. Cabin nose needs to read as a bus at a glance. Side mirrors must have solid mounts.

| ID | Near / middle / far triangles | Pivots |
| --- | --- | --- |
| `wren` | 6,800 / 1,550 / 264 | `body` zero and four wheel parts exactly as on the car fleet at levels 0 and 1. Far may use body only. Both near and middle also have `entryFore` at (−1.154, 0.329, 3.155) and `entryAft` at (−1.154, 0.329, 2.039). |

The kerbside entrance is on **−X** between Z 2.039 and 3.155. Open the shell here between Y 0.329 and 2.379 m. Fill the hole with two tall sliding glass leaves meeting at Z 2.597. Each is 0.558 m wide in Z and up to 0.048 m deep in X. Outside surface at X −1.155. Use the separate parts above and design both halves to slide outward and apart. I will handle the movement. Model a recessed non-slip entrance, level floor from the kerb edge to Z −1.55 at Y 0.329, contrasting yellow nosing and a raised engine deck over the rear axle. Keep a 0.62 m wide path towards the centre aisle. Leave out interior furniture, driver instruments, waiting people and seats. Those are added separately.

The **+X** driving side has one ordinary service door. Integrate it in the body mesh like the lorry, with a flat wall, glass above, a black perimeter seal and a handle. I cut it out at runtime with Z 1.959 to 3.031, Y 0.51 to 2.322, front edge vertical. Upper window from Y 1.176. Do not close the interior off with a solid box behind the glass. Driver eye (0.546, 1.803, 2.391). Use the `window` material for windscreen, back glass, entrance glazing, side windows and service door glazing. Side saloon windows should run from about Y 1.098 to 2.326 with slim mullions for a good view of passengers. At the near level form a hollow body with real glass cutouts, a dark lined ceiling and a visible floor.

Forward and rear lamps must be `lamp` and `tail` facing ±Z between 0.31 and 1.9 m above the road, within 0.12 m of each bumper end. Number plates are blank `mark` rectangles, 0.522 × 0.112 m facing ±Z on the centreline, below Y 1.4. Keep each plate unbroken as two triangles on the near model. The two destination displays should be inky black on flat centred faces at Y 2.58, 1.72 × 0.33 m on the front and 1.37 × 0.28 m on the rear. Supply exact Z for the lit text. No operators' names, text or numbers in geometry. Preserve the flash, blind, roofline, wheelbase and door seams at distance.

## Steel Valley • Wren saloon

Carry the Rise stripe inside. The cut velvet moquette is dark ultramarine #233451 with paired narrow orange #f69b3a and turquoise #36afa8 flashes in a broken rising chevron. Piping and moulded backs in charcoal #243342, old yellow #ffbf42 rails, dark pressed steel legs. Scale details for a camera in the aisle and a second look through the windows in a moving street scene. Seat pads have 22 to 32 mm rounded corners. Keep aisle handles blunt and make the silhouette distinct against a bright window. No alpha, high-contrast neon or real operator insignia. All models use +Y up and +Z towards the windscreen. All are static with a single named `body` pivot at zero and sit in a moving frame supplied by the renderer.

| ID | Near triangles | Origin and dimensions |
| --- | ---: | --- |
| `wrenchair` | 420 | Ground under hip, one forward-facing left window seat. Width 0.494 m, Z −0.225 to +0.292. Padded seat top at Y 0.443. Backrest Z −0.205, top at Y 1.09. Open handle on top to Y 1.165. No armrest. One pedestal and a floor foot. Mirrored on right at runtime. |
| `wrenbench` | 890 | On the raised engine deck centred under four hips, X ±0.789 and ±0.263. Width 2.088 m. Same cushion height, fore/aft range and language. Use a shared plinth. Keep all grab handles below 1.22 m. |
| `wrenfare` | 640 | Floor at centre of the ticket machine base. Maximum width 0.186 m and depth 0.244. Slender column, rubber buttons and receipt slot, a green status lamp on an angled contactless target facing −X. Max Y 1.27 m. |
| `wrenstow` | 430 | Centre of the flat top over the left front wheel. Small tubular luggage shelf with two original pieces of luggage. X ±0.155 m, Z ±0.445, base Y 0, top Y 0.646 m. Keep the aisle side at +X. |

The six lower seats sit on the level saloon floor. The row spacing is 0.73 m. The front row is behind the front arches. Preserve the view down the aisle, the right hand driver's existing plinth and the space inside the sliding door. The rear bench sits at bus-local Z −3.14, floor Y 0.780. The renderer places all passengers using the existing seated leg rig and uses the hip locations above. No figures, controls, wheels, floor panels or whole-body edits in the furniture pack.

## Steel Valley • Wren driver's desk

A right-hand low-entry driver's pod for a city bus. Reference the Wren shell, the saloon fabric and the existing instrument positions in `art/Models/cabins.py`. Graphite fascia, pebble grey raised switch consoles, bands of petrol blue and marigold, tactile red and green door switches in black sleeves, narrow ventilation grilles and radiused rubber lips. Rounded rectangular horn boss and a simple three-spoke wheel. Small corner radii of 0.004 to 0.014 m. Surfaces face −Z towards the driver in this asset. The engine adds sliding passenger doors, a ticket reader, windscreen pillars, mirrors, wipers and a windscreen.

`cabin_wren`, one level up to 5,800 triangles. Body part `body` with origin at the driver's eye, +Y up and +Z forward. Fascia extends only X −0.562 to +0.494, Y −0.67 to −0.189, Z 0.563 to 0.96, leaving the left side open. The dashboard top can rise to −0.133 around the instrument hood. Live instrument dial centres at X ±0.076, Y −0.223, Z 0.615. Preserve the two blank discs to radius 0.059. Use the same hand and instrument clearances as the existing vehicles. Put a dark blank radio face at X −0.392, Y −0.260, Z 0.585 with the same clearances as `cabin_work`. A second dark panel, the next stop annunciator, sits on the left end of the pod at X −0.392, Y −0.157, Z 0.640. Leave 0.260 × 0.061 clear for the lit words. Surround this one with a little hood to keep the glare out. The steering part `wheel` is upright in XY at pivot (0, −0.252, 0.420). Centre line radius 0.172, outer radius 0.190 m. Leave the top half open except the rim. Do not tilt the wheel. All seating, floor, accelerator and braking controls and body panels are supplied separately.

## Steel Valley • River Street shed and stands

A Sheffield municipal route with older ironwork and repainted enamel inserts. Warm brick #935036, glazed biscuit #e2cb9c, off-white vitreous sign #efe3c9, salt-stained petrol #124753 and marigold #f6a931. Pale sage roof edge #638274, dark wet edges, faded turquoise uprights and brushed aluminium. The small lantern motif from the Wren tail recurs on the flag and the depot. Spare, well-maintained street equipment. Open structures need backs too. Use rolled corners on the canopy with 25 to 45 mm radii and 10 to 20 mm bevels on the window and hood edges. Foundations may sink by 0.21 m to accommodate a hill.

All metres, +Z faces the street, +Y up. One static `body` part at zero per level, origin centred in plan at paving height. The kerb is 3.42 m in front of the shelter or 0.67 m in front of the flag. Avoid anything that sticks into traffic. Store these three models together in `busstop`. The engine adds names, numbers, a line diagram and the timetable. No geometry for words or numbers. Give the exact faces and Z coordinates to use for the lettering.

| ID | Near / middle triangles | Contract |
| --- | ---: | --- |
| `stand24` | 1,850 / 452 | 3.88 m across × 1.652 m deep. Open front. Canopy crown Y 2.78. Two columns at X ±1.68, arch braces, roof rain runnels, rear three-seat lath bench with top Y 0.448, rear enamel timetable, vented half-sides and kick plates. Keep the front open to the pavement. Long front empty fascia at Y 2.38 to carry a name up to 2.99 × 0.27 m. Small route medallion. Slim cream lamp lens facing down. |
| `flag24` | 536 / 144 | Narrow metal pole, front and back enamel flag blanks (0.536 × 0.648 centred at Y 2.68), a smaller timetable case at Y 1.48, capped foot. Maximum width 0.632, depth 0.22. Ink against light cream with a marigold header. |
| `riveroffice` | 3,200 / 738 | A tiny single-storey tramway timekeeper's office. Width 3.56 m × depth 2.26. Eaves at Y 2.9 m, ridge at Y 3.68, raised brick plinth, glazed mid-century windows with a tiny lit clerk's half shutter on the front. Full roof overhangs up to 0.26 m. Deep petrol fascia above the window at Y 2.59, blank for the 2.78 × 0.24 m name. Cast clock machine centred at X −0.92 and Y 1.41 with side handle, ticket slot and ivory dial. Empty dial for moving hands. Add a little outside lamp and downpipe. Render the clock case as part of the fixed office. |

The bench and office contain no figures. Use an opaque, legible timetable sheet mounted on the rear wall. No opaque car window pane over a readable surface. Use negative space and simple slats to see across the road. For lit panes use the normal window or lit channels and give the inside supporting geometry to read as an actual little building. Let the silhouette carry to the middle model.

## Steel End • Pennine Rail

A two-car late local for a terminus on the edge of Sheffield. Original fictional stock from the same era as the Wren, though the railway owns the line. Thick warm brick red #b84432 lower panels, pearl #efe9d9 shoulders, charcoal window surrounds #1b2e3b, a narrow saffron stripe #ffc442 and blue-green storm roof #446069. Safety yellow ends, inset cab face like a shallow bay window, old horn grille and marker lamps. Poster paint can fade at the shoulders. Two or three planes around the 0.24 m roof shoulder and 30–75 mm cab corner bevels. Lose a few fasteners long before losing the stance, mechanical shadow or paint pattern. No real logos, numbers or lettering.

* One powered driving car named `pennine`. Origin midway between the rails at railhead height. +Z points at its cab. The game couples a second instance in reverse. Length 17.90 m over couplers, body from Z −8.71 to +8.71. Maximum body width 2.726 m at waist, floor at Y 0.925 m, roof crown at 3.684 m. Behind the inner end the gangway collar goes to −8.94. Driven on standard gauge with two dark bogies about Z ±5.84. Axle spacing 2.22 m, tyre running face centred at X ±0.748, radius 0.404. Keep wheels and bogies fixed to the body. Hints of springs, battery boxes, horn cowls and windscreen seals catch light.
* A heavy roof, plank underframe, headlight cluster, large dark front and side glass with credible driving and seating divisions. Ink and light can be opaque as in the other road stock. Leave a black front destination panel at least 1.44 × 0.265 m above the windscreen and the same on each side. The game draws lettering on these faces. Report exact centre and size in metres. Give the head and tail lamp centres too. Fin on the ends and warm light behind door vestibules. Real open doorways, rubber edge, floor, warm interior reveal and partition. The animation should expose a clear gap up to 1.97 m above the floor, with a small yellow step. Interior behind the rest of the windows may be suggested with dark opaque glass. No passenger figures.
* Passenger doors are centred at Z +4.02 and −4.02, on both sides. 1.28 m opening per pair. Each individual leaf 0.64 m wide, seated against the body, pivots at X ±1.363, Y 0.925, Z (opening centre ±0.32). Code moves leaves out 0.092 m and apart by 0.652 m each. Use eight named parts, first letter L or R (−X or +X), second letter F or B (opening +Z or −Z), third letter f or b (leaf +Z or −Z). Examples `LFf` and `LBb`. Keep bogies, coupler, headlights, gangway, floor, bulkheads and all other geometry in `body`. Each car faces away from the other.
* Full model 8,800 triangles, second model 2,900 triangles with identical joints, far 560 with a single fixed part, doors closed. Same Blender adapter and materials. Preserve the joint origins through export. No baked-in track or platform.

## Steel End • platform furniture

The railway meets a short street of foundries on the edge of the fields. A Pennine halt, with blue engineering brick below rusty red brickwork, local stone lintels, stitched and scalloped maroon bargeboards, honeyed window bays, cream and red enamel and a dark slate roof. Distinct from the municipal time office. A restrained ridge emblem on the gable echoes the nose of the Pennine unit. Reference the previous scales and Blender handoff. One pack `steelhalt`, one static `body` at zero per model at each level, +Y up, +Z to the platform. Foundation below Y 0 by 0.16. Clean bevels around castings at 5–15 mm, stone and timber 15–30 mm. Materials for glass and light as on the depot. Keep the printed faces blank. Give centres, sizes and normals in the handoff.

* `bookinghall`, 5,400 / 1,140 triangles. A little country ticket office, closed to the public. Width 9.14 m along X, depth 2.90 m along Z, walls to Y 3.25 and one projecting gabled roof over a lighted bay to Y 5.05. Include your own slate roofs and platform canopy, filigree gussets in silhouette, timber fascias and chimneys. Fit the **entire** building in X ±4.88, Z −1.66 to +2.92 and Y ≤5.86, with no structures reaching beyond Z 1.53 below 2.35 m. Layer the windows, door, brick plinth, lit vestibule, booking hatch, chimney pots and drainpipe. The canopy is cantilevered, leaving the platform clear. A blank cream sign for STEEL END (2.46 × 0.33) with dark border must be legible from the train, and a small period poster frame on the platform wall. Report the precise wall footprint and keep the back finished for road views.
* `linekey`, 1,680 / 352 triangles. A cast iron single-line staff instrument and bell on a pillar. Bounding footprint X ±0.31, Z ±0.255, top 1.68. Waist-high lever, ringed brass bell, a ticket aperture, plinth and handgrip. The game supplies a horizontal brass staff in its forward slot, indicator lights and lettering. A blank cream label for LINE CLEAR and cutouts for red and green lenses ~56 mm in diameter. Visible from the +Z face. Give slot, lights and label locations. Should look like station equipment, never a modern vending machine.
* `penninebench`, 728 / 164. 2.1 m wide × 0.62 m deep, traditional round-ended ribbed metal arms, cream rails, red curved iron legs, five or six warm timber laths. Top of seat Y 0.447, clear seat positions X 0 and ±0.65 metres. No words.
* `totem`, 496 / 154. 2.87 m long maroon station nameboard with a thin white outer line and generous bevelled original profile. Twin feet X ±1.01. A blank 2.33 m × 0.36 m cream-lettering area on deep red, both sides facing ±Z at Y 1.92. Height ≤2.4 m. Maximum depth 0.21 m.

## Steel Valley • the staff

The platform instrument accepts one miniature brass railway staff. The driver's hand carries it from the Wren. The insert close-up uses the same object. A plain turned key with worn brass collars, a longitudinal red enamel identity stripe and two distinctive recessed bands. Same palette as the operator's bell, with amber highlights and dark bronze bevels. The ends and the grip must read from both sides. A warm glow comes from nearby lights. All parts use ordinary metal or paint.

One static model `brassstaff`, packed as `staff`, one near level, a single `body` with its pivot exactly at the centre of the grip. Long axis X, 0.288 m overall length. Y up, +Z faces the worker. 26 mm maximum diameter to fit the 30 mm slot on `linekey`. Leave the central 94 mm free of projections. Shallow 1–2 mm bevels, minimum of eight radial faces near the ends. Use at most 840 triangles. No lettering. Leave the rest of the instrument as it is.

## Steel Valley • close-up delivery

* `staffhand` in the `staffhand` pack. The courier holds the miniature brass staff between fingers and thumb, then places it against the shallow horizontal mouth of the instrument. One right hand and wrist, no actual staff or arm included. Match the existing courier skin channel `skin`, the navy cuff on `people` and the shapes on `cyclegrip`. A plain hand with short neat nails and gently squared fingertips. Subtle 2–4 mm bevels. 1,300 triangles including joints. One level.
* Hand coordinates are those of a driver looking at the instrument. X runs to the right along the staff, Y up, Z forward towards the machine. Fingers above, thumb underneath. Origin in the middle of the shaft, 9.5 mm radius for 47 mm either side. Index finger on the −X side, little finger on +X. The driver pinches the grip from the near side. No part of the fingertips or thumb may project more than 6 mm beyond the centre in Z. Keep the fingers against the grip within X ±45 mm. A gently fanned palm, credible knuckles and tendons. Wrist opening centred at (0.019, −0.014, −0.128), 34 mm radius. Close the back under the sleeve. Give the wrist a short navy cuff.
* Use three parts `body` for wrist and palm at zero, `fingers` for the four fingers together at a common base joint, and `thumb` with its own joint. Contact pose is closed. Engine rotates fingers up and thumb down by about 22 degrees around their respective local X axes, then pulls the wrist and arm back. Provide exact joint coordinates. Leave the hand slightly flexed when open. Same Blender adapter and export.
* For `linekey`, match the opening at Y 1.005 to 1.035, X ±0.150, Z 0.19. Cut a real recess into this brass casting. Give the opening a dark back at Z 0.157, with a bronze interior and a bright lip. Keep all existing pivots and the original instrument budget.

## River Street • South Yorkshire

Three street buildings for a cutlery town. Imagine a walk from the works office through a yard of grinders and stampers to a little engineering shed with a raised ventilator at its ridge. Warm engineering brick, grime at the parapet, bullnose brick sills, bold painted cast iron, buff gritstone strings, worn boots and polished handrails. Hammered steel window frames. Dry grey slate and bands of north light. Study the body, stack and buttresses of `forge` in `towns` and use a different end view and roof line on every new building. Keep the close-spaced metal windows, hot brick colours and hand-painted shadows under projecting brick returns visible from the driving seat. The end walls and back are as important as the street front. No shiny glass curtain wall. No lettering or logos.

One pack `riverworks`. Three static models. One `body` each, floor origin at the centre, +Z faces the street. Same Blender adapter, building colours and exported metres as towns. The engine varies `wall`, `stone`, `door`, `accent`, `slate` and `trim` in play. Use the `office` or `window` material on glass with warm shades appropriate to the smaller panes, `wall` on brick with the `stone` material for the running bond, blue engineering brick for the base, metal for rainwater goods. Bevel 50–110 mm at corners, 18–40 mm at castings. Small details at least 16 mm away from the next face. Match the silhouette at three levels.

All three use the old 20 m width by 14 m depth. X ±10, Z ±7, base at −1.20 m. Keep the pavement clear within 2.6 m of ground. Allow trim no more than 0.12 m beyond the sides, 0.28 m at the back and 0.35 m on the front. All have a central door, a plain 3.20 × 0.55 m pale stone plaque facing the street, its visible face at Z +7.030, centre Y 2.78 at X 0. Keep 2.8 × 0.46 m clear for the lettering at near and medium levels. Finish the side windows with real projecting frames or divided lights. Give each building an original, memorable silhouette with the following budgets, in triangles at the three levels.

* `cutlers` • 2,150 / 350 / 84. A three-storey red brick cutlery works, slate hip and dormer loading bay. 9 m eaves and a ridge at about 12.2 m. Corner quoins and bands, cast iron lintels and downpipes, tall multi-light windows at the ends, a timber hoist beam or short glazed penthouse in the upper yard. Some dormers and a lively stepped stack. Use small panes.
* `rolling` • 1,780 / 324 / 76. A double-gabled steel rolling shop, asymmetrical brick piers, one inset loading shutter, warm upper glazing, a long raised metal roof vent, oxide rainwater pipes, a row of blue and buff lozenges in the end brickwork. Eaves near 7.5 and ridges up to 11.0 m. No stack. Have an older closed entrance in one side elevation.
* `grinders` • 1,960 / 336 / 84. Two storeys at the front with buff window bands and a taller stair turret on the left, flat parapet showing a short sawtooth roof behind. Slate blue, dusty cream, bottle green, brick, original moulded decoration. Front cornice near 8.5 m, turret to 13.2 m. Workmen's small-paned shop windows. At the back an independent short flue, or a wide chimney on the exterior wall.

## Steel Valley • smithy ironwork and stock

Pack `millkit`. All in metres, one static `body` per asset, two levels. Match the folded steel, iron oxide and brass on River Street with the palette of Kelham Works. Use `accent` on enamel where the mechanic changes the colour. Weather the steel with planar changes of tone. No lettering. Rear faces matter from the alleys.

* `forgeframes` • 1,170 / 226 triangles. An overlay on the current `forge` in the towns pack. The game supplies the building and all of its glass. In the main level only, divide the three blank panes on each end into six or seven rows of small industrial lights with mullions and opening transoms, sills and downspouts. Their centres are at Z −4, 0, +4. The 2.20 m wide panes are at X ±10.02, Y 1.5 to 7.2. Frame the front's tall arched openings, with 2.5 m wide glass inset at Z 6.78 at X −8, −4, 4 and 8, Y 1.3 to 7.3. There is also a shorter pane at X 0, Y 3.4 to 7.3. Frame and divide these. Add a deep handle and folds to the front door at Z 6.75. Leave the plaque and lettering unobstructed. Add a worn cast iron rain hopper, a couple of flue rings or maintenance irons and perhaps corrugated return-wall trim. Same pivot as `forge`. Preserve the existing footprint. No mesh beyond 10.16 on X, ±7.35 on Z. At the second level, the door and front glass instead sit at Z 7.02, and there are no panes on the sides. Supply simple replacement end windows and one or two crossbars on the front. No distant level.
* `stripcoil` • 870 / 144. Bright sheet steel wound in two large rolls on a timber and metal saddle, axis Z, visible open bores, bronze or navy strapping, warm worn chocks. Feet at Y 0. Width 2.98 m, depth 1.63 m, height up to 1.74 m.
* `barrack` • 860 / 156. Cut lengths of round and square stock in a bolted rack, a few contrasting painted ends and real channels. The bars run along X, stacked in three heights. Width 3.60 m, depth 1.44 m, height 1.94 m. Base at Y 0.
* `toolstore` • 1,460 / 220. A faded corrugated portable workshop with a pitched metal roof, short chimney, a high strip of small workshop glazing wrapped round the corner, a round iron clock on the street face, applied door and frame, lever, contrasting kick plate and two lifting lugs. +Z towards the viewer, pivot centre floor. Width 4.10 m, depth 2.24 m, height including chimney 3.55 m. Roof projections within 0.11 m. Corner strips 35–50 mm, ribs and bevels 18–35 mm. Give the clock a 0.213 m radius blank cream dial, the game supplies two hands. Report exact dial coordinates.

For all three pieces of stock and furniture, return exact bounds. These stand on their own concrete pads above the larger yard. Give stock a convincing contact patch and a usable silhouette at 30 m. Keep the same adapter, live paint, pivot checks and Blender export.

## Jo on the road • close clothing

Jo is the one figure always on screen and close enough to see how the jacket is sewn. Allow **4,200 triangles** for the unique 13-part courier at level zero, including the base head. The updated allowance applies to the player only. Preserve the existing pedestrian budgets. The articulated cap, face and gloves use the separate portrait and grip kits.

Give Jo a mustard waxed storm shell with folded collar, gathered cuffs, salt-grey reflective strips at the sleeves and a half-packed hood. Keep the waist shaped. The cross-body radio satchel should look loaded, with a dark webbing strap touching the coat over the shoulder and across the chest, a sea-green flap, a strong clasp and a small red woven pull. Keep the bag above a cycle rack and clear of the car seat. Trousers tuck over canvas trainers. Accentuate the heels and pocket topstitching where the chase camera sees them. Aim for three clear shapes from ten metres away. Keep yellow, teal and red in that order.

Use the existing people rig with its exact bind coordinates, part names and live paint channels. Sleeves, cuffs and trousers should overlap at every joint through the existing gait. Preserve shoe soles, ankle clearance, neck, grips, hip and outer bag bounds. Keep gear soft and close to the body, with no floating straps. The same garment has to survive a door transfer, a bus seat, cycling, the throwing arm and the ferry deck. Use the ordinary Blender adapter and BTM export.

## Vane Recovery • Double parked

A late-model British cab-over transporter. One non-player lorry in motion at a time. Give the cab a pale old ivory body, oxblood skirt and a dark industry-blue steel bed. Repeat a broken vermilion V on both doors and use conspicuous angular amber and red chevrons on the tail. The rear view should give it away even before the player can see the duplicate Midge. Make the machinery convincing at arm’s length on foot, with readable lamp clusters, clear glazing, a clipped form in a waterproof box on the verge side and worn metal skids. Keep the palette, bevels and BTM axes above. No real badges.

Use a dedicated recovery pack with LOD 0/1/2 triangle ceilings 6800 / 1550 / 280. Model the 7.20 m x 2.34 m lorry in +Z as usual. Keep the deck riding surface at y=1.12, centred laterally, and clear from z=-3.51 to +0.70 up to 2.75 m tall. Our marked Midge, centred at z=-1.39, is 2.03 m across the mirrors and 3.96 m long. The code supplies it, the running cable and lights. The rack behind the cab should stand forward of the bonnet by at least 100 mm. No obstructions at the back of the bed.

The rear extension is a separate part named ramp with pivot (0,1.12,-3.55), modelled horizontal straight back along -Z to z=-7.95. Its two top running surfaces align with the bed at y=1.12, over x=±0.76. Width per skid is 0.50. Provide tooth or tread hints. Keep all metal below the running surface except a shallow return at the outside. The engine slides the pair out, pitches the ramp onto the surface, moves the car by its axles and draws a winch cable. The extension stows out of sight. Wheels are frontL/frontR/rearL/rearR in highest and middle detail. The shell is body. The far level can have fixed wheels and no ramp. List precise hardpoints in the recipe for amber lights, form, winch and lettering.

## The kingfisher, the grid and the pitch

The Cairn Six is a 1990s British shooting brake, 4.79 m long with a flat long roof and three stacked red stones on each side of the tail. Keep the three stone badge, wet petrol blue enamel and the turbine wheels visible from the rear chase camera. The wheel and door pivots in brief 85 are also used by the interactive cabin, opening panels, first person mirrors and steering tests. Do not put door parts in the Blender file. The engine cuts them from the body.

| Object | L0 / L1 / L2 triangle allowance | Coordinates and sockets |
|---|---|---|
| cairn | 6200 / 1260 / 210 | ground centre, +Z nose, wheels at x ±0.795, y 0.345, z ±1.405 |
| comfort, reg, imogen | 5100 / 1200 | 13 parts, standard walker pivots. Character height and motion belong to the runtime |
| matching portrait heads | 2900 | head, eyes and closed at (0, 1.5, -0.005). Keep the fittings with the head |
| comfortzone | 7300 / 1850 / 265 | +Z open front, level threshold, 10.8 × 6.5 m |
| salesdesk, clubchair | 1700 / 410 and 1800 / 425 / 79 | base centred, +Z customer side or seat front |
| zonecup, plipper | 572 / 118 and 540 / 112 | table level, starting upside down or laid flat |

The H roads run east to west and the V roads north to south. Carry the grid into the cast concrete, thin metal windows, trees and paths. Meridian's deep blue-green paint (#17303d), cream enamel (#f4eee0) and yellow lettering (#e9bb53) survive the transition to night. Ground is sage, the first floor orange and the roof blue. Keep the scale at three storeys. Leave the long horizontal view under the decks open.
