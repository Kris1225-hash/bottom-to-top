#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
mkdir -p Build
export CLANG_MODULE_CACHE_PATH="$PWD/Build/Modules"
core=(Source/{Math,MultiStorey,MetalSupport,District,Offshore,Roads,Mainland,Clydeside,Platers,Doo,Doocot,DooGame,BoxOffice,BoxLines,Tickets,CabPatrol,Concert,BeatSync,Land,SeaBed,Harbour,Highland,BlackIsle,OldFerry,PennyBank,Keast,KeastCrossing,Wildlife,Gulls,SafeHarbour,SmallChange,SmallChangeLines,Pastures,Canopy,HighStreet,Sentries,Market,Zebras,PanelWear,NorthHead,RecoveryRoute,Recovery,TowLane,Catalog,CairnSheets,CairnSheetHost,MiltonBoulevards,WickPost,WickVisit,PipComb,PipMarch,Morning,PipTow,PilotLines,PipCar,PipBus,ParadeCoach,HedleyBoarding,LotTraffic,LotWay,LotPilot,PenrynSale,AtTheGate,Ling,DownClock,LotLines,LotPress,LotRun,LotSpeech,RingPoses,QuayProof,LotRivals,LotGulls,SaleRoom,Gently,GentlyPilot,FishQuay,FishQuayNav,HalfBoard,HarbourStop,Suitbag,TheRail,RagMarket,BiscuitSites,BiscuitBook,Biscuit,LampFall,Knockdown,MKReturns,PaperRoute,SellerLife,PressCopy,ShortCut,PressOffice,MooringGarden,LongStay,LongStaySave,CairnSpec,Cairn,Meridian,ComfortZone,VisitorPass,VisitorDrive,DemoWheel,DemoStreet,DemoDrive,CodShop,MugGame,CairnLines,Demonstrator,Dealer,DealerRun,CabJump,CabJumpDrive,DeckDrive,ClydeSigns,Stairs,NorthernFacades,BlockPlans,Household,Redway,Wayfinding,SteelValley,Terminus,BusShift,GridCourse,Kelham,Navigation,Contracts,Getaway,Kite,WeedBank,PoliceBand,Blackbird,Displaced,Script,Airwaves,ClydeLinks,SlipwayStories,SmallLight,Callboxes,ServiceStops,Lifts,Workshop,FlipSide,FirthSave,Darts,GridLap,Game,Plover,Film,Seamanship,Soundings,Pilotage,Freight,Survey,Crane,Relay,Radio,Fieldwork,Crossings,Street,PavementContact,CornerLines,CornerLife,Patrol,Driveline,Walking,Weather,Physics,Replay,OpeRide}.swift)
if [[ "${1:-}" == "--guide-data" ]]; then
    mkdir -p Build/tmp/pdfs
    swiftc -j 3 -swift-version 5 "${core[@]}" Tools/RouteGuide.swift -o Build/RouteGuide
    exec Build/RouteGuide Build/tmp/pdfs/roads.json
fi
swiftc -O -whole-module-optimization -num-threads 10 -swift-version 5 "${core[@]}" Source/{DayOut,MorningTake,LotTake,DooPilot,GantryPilot,BoxRide}.swift Tests/{Sim,LotRivalsTests,LotRivalsPressure,FishQuayTests,HalfBoardTests,SellerLifeTests,DooTests,DooFlightQA,Traffic,ZebraTraffic,PavementContactTests,StreetLifeTests,CornerLifeTests,KeastCrossingTests,BankParking,RampPilot,RampDriveTests,RampCrawlTests,MeridianParkingTests,SentriesTests,DayOutChecks,DayOutFerryChecks,LongStayTests,CabJumpTests,VisitorPassTests,DemoDriveTests,DemoWheelTests,CairnSheetTests}.swift -o Build/Sim
Build/Sim "$@"
