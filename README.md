# Train Simulator BD

A mobile-first, offline 3D Bangladesh Railway simulator prototype built with Godot 4.

## Gameplay flow

3D logo → verified route endpoints → train selection → coach setup → passenger boarding → signal check → first-person driver cab → driving → destination stop / completion.

## Current prototype systems

- Procedural 3D railway, locomotive, coaches, freight wagon, station, passengers, signals and level crossing.
- Throttle increase/reduction, gear speed caps, consist-mass effect, service/emergency braking and horn.
- Curved track sections, moving scenery, wheel rotation, junction route choice, signal stop, destination stop, passenger coaches with visible couplers, freight wagons with cargo loading, cab gauges and front/rear camera toggle.
- Clear/fog/rain/storm weather, day/night lighting, synthesized engine/rolling/horn/station chime audio.
- Local timetable data and no runtime API/server dependency.

## Railway data

The local seed data contains 84 selected Eastern and Western Zone train-direction records transcribed from Bangladesh Railway intercity timetable No. 54, effective 10 March 2025. It includes service names, train numbers, weekly off-days and endpoint station/time information.

The data does not yet contain every train or verified intermediate station sequence, platform numbers, surveyed route geometry, track gauge transitions or operational speed restrictions. See [data notes](data/README.md).

## Build and validation

GitHub Actions validates the project and exports an ARM64 Android debug APK artifact for device testing. The APK is debug-signed and is not a Play Store release. No runtime network permission is requested. Android device rendering, touch, audio and performance still require testing.

See [development status](docs/DEVELOPMENT_STATUS.md) for implemented systems and known accuracy limits.
