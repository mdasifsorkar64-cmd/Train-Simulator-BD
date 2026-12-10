# Development status — gameplay-completion

This branch is a development build. GitHub Actions is configured to export a debug-signed ARM64 Android APK artifact after the timetable and Godot headless checks pass.

## Implemented in the current prototype

- 3D procedural Bangladesh-inspired landscape, railway track, locomotive, coaches, freight wagon, platform, passengers, signal and level crossing.
- Acceleration and coasting based on throttle increase/reduction, gear-based speed caps, consist-mass effect, stepped service brake, brake release and emergency brake.
- Curved track sections, camera curve-following, moving scenery, animated wheels, visible coach couplers, and a selectable junction branch with a wrong-route fail state.
- A visible in-world red/green signal: it turns red at 400 m, the signal post is placed at the 450 m travel marker, and the train must stop before proceeding; passing the 500 m fail boundary while still moving causes failure.
- A moving level-crossing barrier closes during the 240–360 m crossing window; the junction switch is available from 620–720 m and the selected route must be the destination branch.
- Passenger coach consist with visible couplers and boarding/door-close flow; demo freight consist with cargo wagons and cargo loading/lock flow.
- Destination stop requirement and completion/retry flow.
- Clear, fog, rain and storm modes; storm lightning flash and weather-dependent speed limits.
- Offline generated engine, rolling-tone, horn and station chime audio.
- Landscape mobile orientation, keep-screen-awake setting, responsive HUD sizing for phone landscape widths, enlarged touch controls, cab speed/throttle/brake gauges, journey progress bar, front/rear camera toggle, and scenery-position restoration when pausing and resuming.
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

The Godot 4.4.1 headless validation workflow checks timetable JSON, imports/parses the project, and launches it headlessly. Commit `07d8be8e1f1fb3ee2b91e4abd55a0d8e14b42d37` completed all three checks successfully. The latest trackside-distance, pause/resume restoration, responsive HUD, throttle reduction, coach couplers and freight loading changes are being revalidated. Android device rendering, touch, audio and performance tests have not been completed. The workflow also exports a debug-signed ARM64 Android APK artifact for testing; it is not a Play Store release. Android device rendering, touch, audio and performance tests remain outstanding.
