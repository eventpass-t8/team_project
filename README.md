<p align="center">
  <img src="app/assets/brand/logo_rose.png" alt="YorPass logo" width="120" height="120">
</p>

<h1 align="center">YorPass</h1>

<p align="center"><strong>Discover. Register. Attend. Verify.</strong></p>

<p align="center">
  Campus clubs publish events, students register in a few taps and get a signed
  QR ticket, and door staff check them in, even without network.
</p>

<p align="center">
  <img alt="Flutter 3.44" src="https://img.shields.io/badge/Flutter-3.44-02569B?logo=flutter&logoColor=white">
  <img alt="Dart 3.12" src="https://img.shields.io/badge/Dart-3.12-0175C2?logo=dart&logoColor=white">
  <img alt="Node.js 24" src="https://img.shields.io/badge/Node.js-24-5FA04E?logo=nodedotjs&logoColor=white">
  <img alt="Express 5" src="https://img.shields.io/badge/Express-5-000000?logo=express&logoColor=white">
  <img alt="TypeScript" src="https://img.shields.io/badge/TypeScript-strict-3178C6?logo=typescript&logoColor=white">
  <img alt="MongoDB 8" src="https://img.shields.io/badge/MongoDB-8-47A248?logo=mongodb&logoColor=white">
  <img alt="License Apache 2.0" src="https://img.shields.io/badge/license-Apache--2.0-blue">
</p>

<p align="center">
  <a href="https://yorpass.netlify.app"><strong>Open the web app</strong></a> ·
  <a href="https://drive.google.com/file/d/13O3NKBTj72mxP2HwQIQSoniZ7wYROw0Y/view?usp=sharing"><strong>Download the Android APK</strong></a> ·
  <a href="docs/architecture.md">Architecture</a> ·
  <a href="docs/api-conventions.md">API reference</a> ·
  <a href="docs/team-contributions.md">Team</a> ·
  <a href="docs/decisions.md">Decisions (ADRs)</a>
</p>

> YorPass is the name of the app built for project **T8 "EventPass"** of the
> *Advanced Mobile Development* course. The repository and a few technical
> identifiers (the organisation `eventpass-t8`, the Dart package `eventpass`)
> keep the project's original name.

## Contents

- [About](#about)
- [Who uses YorPass](#who-uses-yorpass)
- [Features](#features)
- [Technology choices](#technology-choices)
- [Architecture](#architecture)
- [Data, privacy and security](#data-privacy-and-security)
- [Team](#team)
- [Repository structure](#repository-structure)
- [Getting started](#getting-started)
- [Online demo](#online-demo)
- [API overview](#api-overview)
- [Testing and CI](#testing-and-ci)
- [Screenshots](#screenshots)
- [Known limitations](#known-limitations)
- [Documentation](#documentation)
- [License and credits](#license-and-credits)

## About

**The problem.** On a campus, clubs organise concerts, talks and parties,
but events are announced in scattered chats, registrations end up in shared
spreadsheets, popular events are overbooked or half empty, and at the door
someone ticks names on paper or trusts a screenshot. The entrance is also
where the network is the weakest.

**What YorPass does.** It brings the whole path into one app:

1. clubs publish events with a capacity;
2. students discover them, register and get a ticket, or a place on a waiting
   list that is promoted automatically when someone cancels;
3. a confirmed ticket shows a QR code signed by the server, available even
   offline;
4. organizers and door staff scan it; each ticket can enter only once, and
   scans made without network are synchronised later;
5. organizers follow registrations and attendance on a dashboard.

The rules that matter (never oversell, waiting list order, who may do what,
one check-in per ticket) are enforced by the API, not by the app, so they hold
even under concurrent requests or a modified client.

## Who uses YorPass

| Actor | What they can do |
|-------|------------------|
| **Student** (any signed-in user) | Browse and search events, see what is on this week, register or join the waiting list, show a QR ticket, cancel a registration |
| **Organizer** (club role) | Create, edit and cancel the club's events, follow the event dashboard, scan tickets, manage club members |
| **Door staff** (club role) | Scan tickets at the entrance, online or offline |
| **Admin** (global role) | Create and archive clubs and name their organizers; no automatic access to club data (events, dashboards, check-ins stay with the club) |

Club roles are memberships, so the same account can be a student everywhere
and the organizer of one club.

## Features

**Accounts and sessions.** Register, sign in and sign out; passwords hashed
with Argon2id; short access tokens refreshed silently with rotating refresh
tokens; sign-in and register rate limited. Show/hide password field.

**Events.** Search with debounce, upcoming filter, infinite scroll, a "This
week" carousel on Home, event details with place counts, and an offline copy
of the list shown with its date when the network is down. Organizers create,
edit and cancel events with server-side validation errors shown under each
field.

**Registration and tickets.** One tap to register: the server answers
*confirmed* or *waiting list, position N*. "Tickets" lists my registrations,
cancels them instantly (optimistic update, rolled back if the server refuses)
and works offline. The details page shows "You are registered" when I already
hold a ticket.

**QR tickets.** Each confirmed ticket has a QR code: an Ed25519-signed token
with no personal data, drawn black on white in both themes and kept on the
phone for the entrance.

**Check-in.** Organizers and staff open the scanner from the event page. The
server checks the signature, the event, the scanner's role and the ticket
state, and accepts each ticket once. Scans taken offline wait in a durable
outbox and are synchronised later with idempotency keys.

**Organizer dashboard.** Confirmed, waiting, cancelled and checked-in counts,
places left, attendance rate and registrations per day, computed by one
MongoDB aggregation.

**Experience.** Light and dark themes (System by default), a floating
four-tab bar (Home, Tickets, Clubs, Profile), loading, empty, error and
content states on every screen, motion that respects the phone's
"remove animations" setting, and text that stays readable at large font sizes.

## Technology choices

| Layer | Technology | Role in YorPass | Why this choice |
|-------|-----------|-----------------|-----------------|
| App | **Flutter 3.44 / Dart 3.12** | One code base for the Android app and the web app | One team, two targets, the same tested code; the course's mandated stack |
| App | **flutter_bloc** (Bloc + Cubit) | Screen state | Explicit events and states, testable with `bloc_test`; event transformers solve real problems (debounced search, droppable paging) |
| App | **Dio** + interceptor | HTTP | One client with the token and a queued silent refresh, instead of one HTTP call style per feature |
| App | **go_router**, **get_it** | Navigation, dependency injection | A pure, unit-tested route guard; one composition root (`core/di/injection.dart`) |
| App | **flutter_secure_storage**, **shared_preferences** | Device storage | Tokens, tickets and QR copies in the Keystore or Keychain; non-secret caches (events list, theme, scan outbox) in preferences |
| App | **mobile_scanner**, **qr_flutter**, **flutter_svg** | Scan, draw the QR, icons | Camera scanning; QR rendering; official Phosphor SVG icons |
| API | **Node.js 24 + Express 5** | REST API `/api/v1` | A small, explicit framework the team masters; async errors handled by Express 5 |
| API | **TypeScript** (no build step) | Types for the whole API | Errors caught before runtime; Node 24 runs `.ts` files directly (ADR-004) |
| API | **MongoDB 8 + Mongoose** | Persistence | Flexible documents for events and tickets; **replica set** transactions for capacity, waiting list and check-ins (ADR-029) |
| API | **Zod** | Input validation | Every body, query and path parameter parsed; unknown fields dropped; field errors returned as `422` |
| API | **jose**, **argon2** | Tokens and passwords | HS256 access tokens with a fixed algorithm list, EdDSA (Ed25519) for QR codes, Argon2id for passwords |
| API | **helmet**, **cors**, **express-rate-limit**, **pino** | Hardening and logs | Security headers, a single allowed web origin online, credential rate limits, structured logs without the `Authorization` header |
| Tooling | **Docker Compose**, **GitHub Actions** | Local databases, CI | The same MongoDB replica sets for everyone; every pull request type-checked, formatted, analysed and tested |

A few decisions compared with alternatives, with their trade-offs:

* **Signed QR tokens rather than a ticket id in the QR.** A raw id could be
  guessed or forged; a signed token cannot be produced without the server's
  key. The server still re-reads the live ticket, so a signature alone never
  lets someone in. *Trade-off:* key management, and an expiry to choose
  ([tickets-contract.md](docs/tickets-contract.md), ADR-037).
* **Access token + rotating refresh token rather than server sessions.** The
  API stays stateless for most requests; a stolen refresh token is detected
  when it is reused. *Trade-off:* an access token stays valid until it
  expires, at most 15 minutes after logout (ADR-019, ADR-020).
* **An offline outbox rather than requiring network at the door.** Entrances
  often have no signal. Scans are kept on the phone and replayed with the same
  idempotency key, and the server remains the judge. *Trade-off:* a ticket
  scanned twice offline is only detected at synchronisation.
* **A modular monolith rather than separate services.** One deployable API
  with one folder per feature keeps the team's contracts explicit without the
  cost of distributed transactions ([architecture](docs/architecture.md#2-backend-request-pipeline)).

The complete list of decisions, with context and consequences, is the
[ADR log](docs/decisions.md) (38 records).

## Architecture

```mermaid
flowchart LR
  subgraph Clients
    APK["Android app (Flutter)"]
    WEB["Web app (Flutter, Netlify)"]
  end
  subgraph API["YorPass API: Node.js 24 + Express 5"]
    AUTH[auth] --- CLUBS[clubs + memberships]
    EVENTS[events] --- TICKETS[tickets]
    CHECKINS[check-ins + QR] --- DASH[dashboard]
  end
  DB[("MongoDB replica set")]
  APK -- "HTTPS /api/v1, Bearer token" --> API
  WEB -- "HTTPS /api/v1, CORS" --> API
  API -- "Mongoose, transactions" --> DB
```

The API is a modular monolith (`routes → controller (Zod) → service →
model`, with shared `authenticate`, `authorize` and error handling). The app
follows a feature-first Clean Architecture (`presentation → domain ←
data`), with a domain layer that imports neither Flutter nor Dio.

**[docs/architecture.md](docs/architecture.md)** explains each part with its
own diagram: request pipeline, app layers, data model, authentication,
club roles, ticket lifecycle, QR signing and check-in, offline
synchronisation, and deployment.

## Data, privacy and security

**What the server stores.** User accounts (name, e-mail, global role, an
Argon2id password hash that is never returned), refresh tokens as SHA-256
hashes only (deleted automatically when they expire), clubs and memberships,
events, tickets (who registered for what, status, dates), and check-ins
(which ticket, which staff member, when, online or offline). These are what
the service needs to work: capacity, waiting lists, roles and single entry
all depend on them.

**What stays on the phone.** Tokens, the "Tickets" copy and the saved QR
codes in secure storage (per user); the events list cache, the theme choice
and the scan outbox in shared preferences.

**What we minimise.** QR codes contain only a ticket id, an event id and
dates, no name or e-mail. Logs redact the `Authorization` and `Cookie`
headers. Responses never contain password or token hashes. A dashboard
shows counts, not names.

**Security mechanisms.** Argon2id; JWTs verified with a fixed algorithm list;
refresh rotation with reuse detection; per-IP rate limits on credentials;
Zod validation of every input; club-scoped authorization checked on the
server for every action (the app only hides buttons); `404` instead of `403`
when an object must stay hidden; Ed25519-signed QR codes verified against the
live ticket; unique indexes and transactions against overselling, duplicate
tickets and double check-ins; security headers (`helmet`); one allowed web
origin online; secrets only in environment variables, never in the
repository; tests refuse to run against a non-test database (ADR-009).

**What it does not guarantee.** YorPass has not been audited by a third
party. A logged-out access token works until it expires (15 minutes). A QR
code can be shown by someone else than its holder: the first scan wins, and
the scanner does not yet display the holder's name. The offline scan outbox
is stored unencrypted on the staff phone. The free hosting plan sleeps after
inactivity.

## Team

| | Member | Main areas (from the Git history) |
|-|--------|-----------------------------------|
| 1 | [TaniaW777](https://github.com/TaniaW777) | API foundation, authentication, clubs and memberships, initial events and tickets modules, Flutter foundation and auth screens, CI, ADRs; merged the pull requests |
| 2 | [jonathan-onjd](https://github.com/jonathan-onjd) | Tickets `eventId` filter, events and tickets tests, ticket contract updates |
| 3 | [christelle-dehoumon](https://github.com/christelle-dehoumon) | Flutter screens (events, details, forms, registration, tickets, QR, clubs, dashboard, profile), dashboard API module, YorPass design, UX documentation, online demo environment |
| 4 | [Dgkhl](https://github.com/Dgkhl) | Signed QR codes, check-in and offline sync API, scanner and outbox in the app |

Planned responsibilities, the evidence for each line and how we worked
(feature branches, pull requests to `develop`, CI and one approving review):
**[docs/team-contributions.md](docs/team-contributions.md)**.

## Repository structure

```text
.
├── api/                      REST API (Node.js 24, Express 5, TypeScript)
│   ├── src/
│   │   ├── app.ts            middleware and routers
│   │   ├── server.ts         startup (database check, listen)
│   │   ├── config/           environment (Zod-validated), database
│   │   ├── modules/          auth, users, clubs, events, tickets, checkins, dashboard
│   │   └── shared/           authenticate, authorize, validation, errors, logger
│   ├── test/                 node:test + supertest suites
│   ├── scripts/              promote-admin
│   └── docker-compose.yml    MongoDB replica sets: development and tests
├── app/                      Flutter app (YorPass)
│   ├── lib/
│   │   ├── core/             DI, router, network, storage, theme, brand, widgets
│   │   └── features/         auth, events, tickets, clubs, dashboard, check_in, settings, splash
│   ├── test/                 unit, bloc, widget and API contract tests
│   └── assets/               logo, Phosphor icons, Poppins font, event photos
├── docs/                     architecture, API, decisions, contracts, team, screenshots
└── .github/workflows/ci.yml  CI for every pull request
```

## Getting started

**Prerequisites:** Node.js 24 or newer, Docker (for MongoDB), Flutter 3.44
with Dart 3.12, and the Android SDK to build an APK.

### 1. API

```bash
git clone https://github.com/eventpass-t8/team_project.git
cd team_project/api
npm install
cp .env.example .env              # then set JWT_ACCESS_SECRET (the command is in the file)
cp .env.test.example .env.test
npm run db:up                     # MongoDB development (27027) and test (27028) replica sets
npm run dev                       # http://localhost:3000/health -> {"status":"ok",...}
```

The templates contain obvious development values for the QR signing key;
production keys are set only in the hosting platform. Every variable is
described in [api/README.md](api/README.md#environment-variables). To give
a user the admin role: `npm run promote-admin -- someone@example.com`.

### 2. App

```bash
cd team_project/app
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000/api/v1
# Android emulator: --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

The app refuses to start without `API_BASE_URL` and says so on screen.
More options: [app/README.md](app/README.md).

### 3. Android APK

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://<your-api-host>/api/v1
# -> app/build/app/outputs/flutter-apk/app-release.apk
```

A release build needs an **https** API address.

**Troubleshooting.** *The API exits at startup:* a variable is invalid (the
log names it) or MongoDB is not a replica set: run `npm run db:up`. *Port
3000 already in use:* `PORT=3100 npm run dev`, and use that port in
`API_BASE_URL`. *"Cannot reach the server" in the app:* check
`API_BASE_URL` (`10.0.2.2` on an Android emulator, not `localhost`).

## Online demo

| | Address |
|-|---------|
| Web app | https://yorpass.netlify.app |
| API health | https://yorpass-api.onrender.com/health |
| Android APK | [Download from Google Drive](https://drive.google.com/file/d/13O3NKBTj72mxP2HwQIQSoniZ7wYROw0Y/view?usp=sharing) (release build against the online API; it will also be attached to the v1.0.0 GitHub release) |
| Project board | https://github.com/orgs/eventpass-t8/projects/2 |

Demo accounts (password `demo-password-1`): `student@eventpass.test`
(student) and `organizer@eventpass.test` (organizer of the Music Club, 25
events). The API is on a free plan that sleeps after 15 minutes without
traffic: the first request after a pause can take about a minute.

## API overview

All routes are under `/api/v1`, answer `{ data }` (lists add `meta`) and
fail with `{ error: { code, message, details } }`.

| Area | Main routes |
|------|-------------|
| Auth | `POST /auth/register`, `/auth/login`, `/auth/refresh`, `/auth/logout`; `GET /auth/me` |
| Clubs | `GET/POST /clubs`, `GET/PATCH/DELETE /clubs/:clubId`, `/clubs/:clubId/members[/:userId]` |
| Events | `GET/POST /events`, `GET/PATCH/DELETE /events/:eventId` |
| Registration and tickets | `POST /events/:eventId/registrations`, `GET /tickets/me?status&eventId`, `GET/DELETE /tickets/:ticketId` |
| QR and check-in | `GET /tickets/:ticketId/qr`, `POST/GET /events/:eventId/check-ins`, `POST /check-ins/sync`, `GET /events/:eventId/check-in-bundle` |
| Dashboard | `GET /events/:eventId/dashboard` |

Who may call each route, its status codes and payloads:
**[docs/api-conventions.md](docs/api-conventions.md)**. Ready-to-run
requests: [api/requests.http](api/requests.http).

## Testing and CI

| Suite | Command | What it checks |
|-------|---------|----------------|
| API types | `cd api && npm run typecheck` | `src/`, `test/` and `scripts/` with `tsc --noEmit` |
| API tests | `cd api && npm test` (needs `npm run db:up`) | `node:test` + `supertest` on a real MongoDB test replica set: authentication and rotation, rate limits, authorization and memberships, transactions, events, tickets and waiting list, QR and check-in services, dashboard, error handling, startup and test-database guard |
| App checks | `cd app && dart format --output=none --set-exit-if-changed lib test && flutter analyze` | Formatting and lints |
| App tests | `cd app && flutter test` | Bloc tests (success and failure paths), repositories, models, widgets (screens, small screen with large text), route guard, interceptor |
| App ↔ API contract | `flutter test test/integration --dart-define=INTEGRATION_API_URL=...` | The real data layer against a running API (skipped without the variable) |

**CI** ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) runs on every
pull request and on pushes to `main`: API (Compose test database, `npm ci`,
type-check, tests) and app (Flutter 3.44.0, `pub get`, format, analyze,
tests). Both jobs passed on every pull request merged into `develop`,
including the last one (#16). CI does not run the app ↔ API contract tests,
build an APK or test on a device.

**Last local run on the consolidated `develop`** (Node 24.22, Flutter 3.44.9):

* App: format clean, `flutter analyze` without issues, **278 tests passed,
  6 skipped** (the contract tests, which need a running API).
* API: `npm run typecheck` passed. The test suites could not be completed
  locally: the MongoDB 8.0 test container crashed (segmentation fault) while
  creating indexes, on this machine only. These failures come from the
  environment; the same suites pass in CI.

## Screenshots

<p align="center">
  <img src="docs/screenshots/home-light.jpg" alt="Home, light theme" width="200">
  <img src="docs/screenshots/event-details-dark.jpg" alt="Event details" width="200">
  <img src="docs/screenshots/ticket-qr.jpg" alt="Ticket with its QR code" width="200">
</p>
<p align="center">
  <img src="docs/screenshots/home-dark.jpg" alt="Home, dark theme" width="200">
  <img src="docs/screenshots/tickets-empty-light.jpg" alt="Tickets, empty state" width="200">
  <img src="docs/screenshots/profile-light.jpg" alt="Profile and theme choice" width="200">
</p>
<p align="center"><em>The Android app on a phone (release APK, demo student account): Home in light and dark themes, event details, ticket with its signed QR code, Tickets empty state, profile with the theme choice.</em></p>

## Known limitations

* An app started **without network** goes to the sign-in page, so the saved
  events, tickets and QR codes are only usable if the app was already open
  (authentication change proposed to Member 1, see
  [member-3-ux-design.md](docs/member-3-ux-design.md#7-requests-to-other-members)).
* The scanner does not show the ticket holder's name, so a QR shown by a
  friend is accepted if it is scanned first.
* The check-in bundle (public key for an offline pre-check) is served by the
  API but not used by the scanner yet.
* Optional event fields (poster, guests, dress code, category) are read by the
  app but not yet stored by the API.
* No third-party security audit; not tested on iOS devices.
* The online demo runs on free plans (Render, Atlas M0, Netlify).

## Documentation

| Document | Content |
|----------|---------|
| [architecture.md](docs/architecture.md) | Diagrams and explanations of every part |
| [api-conventions.md](docs/api-conventions.md) | Endpoints, roles, payloads, errors |
| [authentication.md](docs/authentication.md) | Tokens, rotation, logout, security choices |
| [authorization.md](docs/authorization.md) | Club roles, permission matrix, `assertClubRole` |
| [tickets-contract.md](docs/tickets-contract.md) | Tickets, waiting list, QR, check-in, offline sync |
| [decisions.md](docs/decisions.md) | 38 architecture decision records |
| [member-3-ux-design.md](docs/member-3-ux-design.md) | User journeys, navigation map, screens, blocs, visual design |
| [team-contributions.md](docs/team-contributions.md) | Who did what, with evidence, and how we worked |
| [deployment.md](docs/deployment.md) | Hosting, variables, release |
| [development-database.md](docs/development-database.md) | Docker MongoDB on Windows and Linux |
| [traceability.md](docs/traceability.md) | Course requirements and where they are met |
| [credits.md](docs/credits.md) | Photos, icons and font licences |
| [design.pdf](docs/design.pdf) | Design document: product, data model, API, screens, plan |
| [report.pdf](docs/report.pdf) | Final technical report |
| [slides.pdf](docs/slides.pdf) | Defence slides |

## License and credits

Code under the [Apache License 2.0](LICENSE). Event photos by Skvazer (used
with permission) and La Cour du Naaba (CC BY-SA 4.0), Phosphor icons (MIT),
Poppins font (SIL OFL): details in [docs/credits.md](docs/credits.md).
Built for the *Advanced Mobile Development* course, project T8.
