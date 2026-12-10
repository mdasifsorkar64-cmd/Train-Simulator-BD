# Bangladesh Railway data notes

## Included seed data

`bangladesh_railway_services.json` contains a selected Eastern and Western Zone intercity service records transcribed from Bangladesh Railway's official Eastern and Western Zone timetable No. 54, effective 10 March 2025.

Western Zone official page: https://railway.gov.bd/pages/static-pages/691997b8933eb65569dde71d

Eastern Zone official page: https://railway.gov.bd/pages/static-pages/691997bf933eb65569ddec51

The timetable confirms the listed train numbers, service names, weekly off-days, origin/destination stations and endpoint times. It does **not** provide a complete intermediate-stop sequence in the seed records. The game therefore must not invent intermediate stations, platform numbers, track layouts, curve radii or distances.

## Network statistics reference

Bangladesh Railway Information Book 2023 reports 533 stations and 3,421.887 route-kilometres at the end of FY 2022–2023. These are historical reference figures, not a live 2026 network count.

Official publication:
https://railway.portal.gov.bd/sites/default/files/files/e20c67d6_51d7_47b1_905e_0cdbc1b7b529/Information%20Book%202023%20Full%20Book%20Final%20Copy.pdf

## Before claiming a route is fully reproduced

- Obtain the latest official timetable for both East and West zones.
- Obtain verified station-by-station sequence and direction for each selected service.
- Verify line gauge, single/double track sections, junctions, crossings, platforms and speed restrictions from authoritative railway material.
- Mark any gameplay-only distances and geometry as simulated, not surveyed.
- Keep the source title, effective date and retrieval date with each imported dataset.

The local seed file currently contains selected service directions from both zones, not every passenger, mail, commuter or freight train. The current game is a prototype using endpoint-verified service names; it is not a complete or operationally accurate digital twin of Bangladesh Railway.
