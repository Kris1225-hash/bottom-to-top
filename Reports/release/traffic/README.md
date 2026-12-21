# Traffic variation

All 96 distinct traffic seeds completed the trip at 60 simulation ticks per second. These were CPU runs of the game simulation. For a pass the driver had to finish the test without errors, reload a save, complete jobs 0, 1 and 7, escape at least once and finish within 16 m of the Dunnet Head node.

| Batch | Trips | Ticks | Impacts with traffic | All contacts |
| --- | ---: | ---: | ---: | ---: |
| [Road](road.csv) | 48 | 5,977,348 | 9 | 29 |
| [Reserve](reserve.csv) | 48 | 5,976,258 | 7 | 33 |

Of the 96 journeys, 82 had no car impact and 43 had no contact of any kind. Vehicle condition at the coast ranged from 80 to 100. The [junction suite](junctions.txt) also checked 1,921 paths, 240 crossings with opposing traffic and 486 jumps over stiles.

Run the following in sequence from the project folder. Each trip uses a separate test profile. The second batch uses the same compiled simulation.

```sh
TRAFFIC_OUT=Build/BatchA ./traffic.sh --long
TRAFFIC_OUT=Build/BatchB ./traffic.sh --reuse --reserve
```
