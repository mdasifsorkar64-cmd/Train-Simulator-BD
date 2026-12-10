# Development status — gameplay-completion

This branch is a development build. No Android APK has been exported from this branch.

## Implemented in the current prototype

- 3D procedural Bangladesh-inspired landscape, railway track, locomotive, coaches, freight wagon, platform, passengers, signal and level crossing.
- Acceleration and coasting based on throttle notches, gear-based speed caps, consist-mass effect, stepped service brake, brake release and emergency brake.
- Curved track sections, camera curve-following, moving scenery, animated wheels and a selectable junction branch with a wrong-route fail state.
- A visible in-world red/green signal that changes with the 450 m stop-and-request-to-proceed rule; passing it while moving causes failure.
- A moving level-crossing barrier timed to the prototype travel scale, and an interactive junction switch window (620–720 m); failing to select the correct branch causes failure.
- Destination stop requirement and completion/retry flow.
- Clear, fog, rain and storm modes; storm lightning flash and weather-dependent speed limits.
- Offline generated engine, rolling-tone, horn and station chime audio.
- Landscape mobile orientation, keep-screen-awake setting and a two-row touch-control grid.
- Local JSON timetable data loaded at runtime from the project; no runtime API or internet connection is used.

## Official timetable data included

The local seed file contains 84 selected train-direction records from Bangladesh Railway Eastern and Western Zone intercity timetable No. 54, effective 10 March 2025. It includes service number, Bengali/English name, off-day, origin/destination and endpoint times.

This is not the complete railway timetable. The current playable selection exposes six route pairs: Sirajganj Bazar–Dhaka, Dhaka–Panchagarh, Dhaka–Rajshahi, Chattogram–Dhaka, Dhaka–Sylhet and Dhaka–Cox's Bazar.

## Important accuracy limits

- The official timetable used here gives endpoint service information, not the full intermediate station sequence for every service. Do not invent stops or station order.
- Precise track geometry, surveyed route distances, gauge transitions, platform numbers, junction layouts and speed restrictions still need authoritative source material.
- The locomotive, coaches, passengers, crossing and environment are procedural prototype meshes, not production-grade scanned or authored rolling-stock assets.
- Physics and audio are gameplay approximations, not validated Bangladesh Railway operating models or field recordings.
- Only the selected timetable records are present; local, mail, commuter and freight services are not comprehensively catalogued.

## Validation state

The Godot 4.4.1 headless validation workflow completed successfully on commit `bfb091a4438fc86ab4a807d1d0c47372c88f285e`: timetable JSON validation, project import/script parsing, and headless launch all passed. Subsequent gameplay changes (visible signal and junction-switch enforcement) are being revalidated. This workflow does not export an APK. No Android device rendering, touch, audio, or performance test has been completed yet.
