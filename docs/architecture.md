# YorPass architecture

This document explains how YorPass is built, with one diagram per concern.
Every diagram was drawn from the code in `api/src` and `app/lib` on the
`develop` branch; component names are the real file, class and route names.
Rules and contracts referenced here are detailed in
[api-conventions.md](api-conventions.md), [authentication.md](authentication.md),
[authorization.md](authorization.md), [tickets-contract.md](tickets-contract.md)
and the [ADR log](decisions.md).

Contents

1. [System overview](#1-system-overview)
2. [Backend request pipeline](#2-backend-request-pipeline)
3. [Mobile app layers](#3-mobile-app-layers)
4. [Data model](#4-data-model)
5. [Authentication](#5-authentication)
6. [Club roles and authorization](#6-club-roles-and-authorization)
7. [Registration and ticket lifecycle](#7-registration-and-ticket-lifecycle)
8. [QR signing and check-in](#8-qr-signing-and-check-in)
9. [Offline check-in and synchronisation](#9-offline-check-in-and-synchronisation)
10. [Deployment](#10-deployment)

---

## 1. System overview

```mermaid
flowchart LR
  subgraph Clients
    APK["YorPass Android app<br/>(Flutter, APK)"]
    WEB["YorPass web app<br/>(same Flutter code, Netlify)"]
  end
  subgraph API["YorPass API (Node.js 24 + Express 5)"]
    direction TB
    AUTH[auth]
    CLUBS[clubs + memberships]
    EVENTS[events]
    TICKETS[tickets]
    CHECKINS[checkins + QR]
    DASH[dashboard]
  end
  DB[("MongoDB replica set<br/>(Docker locally, Atlas online)")]
  APK -- "HTTPS JSON /api/v1<br/>Bearer access token" --> API
  WEB -- "HTTPS JSON /api/v1<br/>(CORS: the web origin only)" --> API
  API -- "Mongoose<br/>transactions" --> DB
```

One Flutter code base produces both clients. They talk to one versioned
REST API (`/api/v1`, ADR-003) that owns every business rule: places,
waiting list order, role checks, QR verification and one check-in per ticket
are decided on the server, never by the app. MongoDB runs as a **replica
set** because registrations, cancellations, membership changes and
check-ins use multi-document transactions (ADR-027, ADR-029).

---

## 2. Backend request pipeline

```mermaid
flowchart TB
  REQ([HTTP request]) --> MW["Global middleware (app.ts)<br/>helmet, cors, express.json 100 kB, pino-http"]
  MW --> ROUTER["Feature router<br/>modules/&lt;feature&gt;/*.routes.ts"]
  ROUTER --> AUTHN["authenticate<br/>verify HS256 access token (jose)"]
  AUTHN --> ACTOR["loadActor<br/>current user + global role"]
  ACTOR --> CTRL["Controller<br/>Zod parse of params, query, body"]
  CTRL --> SVC["Service<br/>business rules, assertClubRole, transactions"]
  SVC --> MODEL["Mongoose models"]
  MODEL --> DB[(MongoDB)]
  SVC -- "AppError" --> EH["errorHandler<br/>{ error: { code, message, details } }"]
  CTRL -- "ZodError (422)" --> EH
  SVC --> RES(["JSON response<br/>{ data } or { data, meta }"])
```

The API is a **modular monolith**: one Express app, one folder per feature
under `api/src/modules/` (`auth`, `users`, `clubs`, `events`, `tickets`,
`checkins`, `dashboard`), each split into `routes`, `controller`,
`schemas` (Zod), `service` and `model`. Cross-cutting code lives in
`api/src/shared/` (`authenticate`, `authorize`, `validation`, `errors`,
`error-handler`, `logger`). Controllers only parse input and shape output;
services hold the rules, so they are tested directly as well as through
HTTP. There is no separate repository layer: services use the Mongoose
models directly (ADR-001).

Every error from every module has the same envelope, so the app maps it
once (`api-conventions.md`, A5). A failed validation answers `422` with the
invalid fields, which the app shows under the form fields.

---

## 3. Mobile app layers

```mermaid
flowchart TB
  subgraph Presentation
    PAGE["Pages and widgets"] --> BLOC["BLoC / Cubit<br/>(flutter_bloc)"]
  end
  subgraph Domain["Domain (pure Dart: no Flutter, no Dio)"]
    UC["Use cases"] --> REPO["Repository contracts"]
    ENT["Entities"]
  end
  subgraph Data
    IMPL["Repository implementations<br/>guard(): DioException -> Failure"] --> REMOTE["Remote data sources (Dio)"]
    IMPL --> LOCAL["Local data sources<br/>secure storage, shared_preferences"]
  end
  subgraph Core
    DIO["Shared Dio + AuthInterceptor<br/>Bearer token, queued silent refresh"]
    DI["get_it: single composition root<br/>core/di/injection.dart"]
    ROUTER["go_router + pure authRedirect"]
  end
  BLOC --> UC
  REPO -. implemented by .-> IMPL
  REMOTE --> DIO
  DIO --> API[(YorPass API)]
```

The app follows a feature-first Clean Architecture (`app/lib/features/<feature>/{domain,data,presentation}`)
with eight features: `auth`, `events`, `tickets`, `clubs`, `dashboard`,
`check_in`, `settings` and `splash`. Repositories return a sealed
`Result` (`Ok` / `Err(Failure)`) instead of throwing, so every BLoC must
handle the error case. One shared Dio instance carries the access token and
refreshes it silently once on a 401, queuing concurrent requests while it
does (`core/network/auth_interceptor.dart`). Navigation is declarative
(`go_router`); one pure function, `authRedirect`, decides who may see which
route and is unit-tested without widgets.

State management uses **Bloc** where an event transformer matters
(debounced and restartable search, droppable paging, concurrent
cancellations) and **Cubit** for single actions (registration, details,
QR, theme, splash).

---

## 4. Data model

```mermaid
erDiagram
  USER ||--o{ REFRESH_TOKEN : "has sessions"
  USER ||--o{ MEMBERSHIP : "belongs to clubs"
  CLUB ||--o{ MEMBERSHIP : "has members"
  CLUB ||--o{ EVENT : organises
  EVENT ||--o{ TICKET : "has registrations"
  USER ||--o{ TICKET : "holds (attendee)"
  TICKET ||--o| CHECK_IN : "checked in once"
  USER ||--o{ CHECK_IN : "scanned by (staff)"

  USER {
    string name
    string email "unique"
    string passwordHash "Argon2id, never returned"
    string role "user | admin"
  }
  REFRESH_TOKEN {
    string tokenHash "unique, SHA-256 of the token"
    string family "rotation family"
    date usedAt
    date expiresAt "TTL index"
  }
  CLUB {
    string name "unique, case-insensitive"
    string description
    string contactEmail
    string status "active | archived"
  }
  MEMBERSHIP {
    objectId club
    objectId user
    string role "organizer | staff"
  }
  EVENT {
    objectId club
    string title
    string location
    date startsAt
    date endsAt
    int capacity "null = unlimited"
    int confirmedCount
    string status "published | cancelled"
  }
  TICKET {
    objectId event
    objectId attendee
    string status "confirmed | waitlisted | cancelled"
    int waitlistSeq
    date checkedInAt
  }
  CHECK_IN {
    objectId ticket "unique"
    string idempotencyKey "unique"
    objectId staff
    string source "online | offline"
    date scannedAt
    date checkedInAt
  }
```

Main indexes (from the models): `users.email` unique;
`memberships {club, user}` unique; `clubs.name` unique with a
case-insensitive collation; `events {status, startsAt}` and
`{club, startsAt}`; `tickets {event, attendee}` unique (one ticket per
person and event, reused after a cancellation), `{event, status,
waitlistSeq}` (waiting list order) and `{attendee, createdAt}` ("My
tickets"); `check-ins {ticket}` unique (one check-in per ticket) and
`{idempotencyKey}` unique (a replayed scan is never applied twice);
`refresh-tokens.expiresAt` TTL (expired sessions are deleted by MongoDB).

References, not embedding, are used throughout: tickets, memberships and
check-ins are queried and updated on their own, and counters
(`confirmedCount`, `waitlistCounter`) live on the event so capacity checks
are a single conditional update inside a transaction.

---

## 5. Authentication

```mermaid
sequenceDiagram
  autonumber
  participant App
  participant API
  participant DB as MongoDB
  App->>API: POST /auth/login { email, password }
  API->>DB: find user (passwordHash selected)
  API->>API: argon2.verify (Argon2id)
  API->>DB: store SHA-256 hash of a new refresh token (new family)
  API-->>App: { user, accessToken (15 min, HS256), refreshToken }
  App->>App: tokens in flutter_secure_storage
  App->>API: GET /events (Authorization: Bearer access token)
  API-->>App: 200
  Note over App,API: later, the access token has expired
  App->>API: GET /events
  API-->>App: 401
  App->>API: POST /auth/refresh { refreshToken } (once, queued)
  API->>DB: mark the old token used, store the new one (same family)
  API-->>App: { accessToken, refreshToken }
  App->>API: replay GET /events
  Note over API,DB: a refresh token used twice = theft suspected:<br/>the whole family is deleted (every session of that chain ends)
```

Passwords are hashed with **Argon2id** (library defaults, measured, ADR-016).
Access tokens are short-lived JWTs signed with HS256 and verified with an
explicit algorithm list (the token cannot choose its algorithm). Refresh
tokens are random, stored only as hashes, rotated on every use and grouped
in families to detect reuse (ADR-019). Logout deletes the refresh token;
an access token already issued stays valid until it expires, at most 15
minutes (documented limitation, ADR-020). Login and register are rate
limited per IP (15-minute window). Full design:
[authentication.md](authentication.md).

---

## 6. Club roles and authorization

```mermaid
flowchart LR
  ADMIN["admin<br/>(global role)"] -- "creates and archives clubs,<br/>names organizers" --> CLUB[Club]
  ORG["organizer<br/>(club membership)"] -- "creates, edits, cancels events;<br/>dashboard; manages members" --> CLUB
  STAFF["staff<br/>(club membership)"] -- "scans tickets at the door" --> CLUB
  USER["any signed-in user"] -- "browses events,<br/>registers, holds tickets" --> EV[Events of every club]
```

There are two levels of roles (ADR-012). The **global** role (`user` or
`admin`) is on the user. **Club** roles (`organizer`, `staff`) are
memberships, so one account can be an attendee everywhere and an organizer
of one club. Every club-scoped action calls
`assertClubRole(actor, clubId, roles)` in the service (ADR-026), inside the
same transaction as the write when the role could change concurrently
(ADR-034). An admin has **no implicit bypass** on events, dashboards or
check-ins: club data stays with the club. The API answers `404` when the
caller may not know an object exists and `403` when it is visible but the
action is not allowed (ADR-024). The app only hides buttons; the server
checks again on every request. Permission matrix:
[authorization.md](authorization.md).

---

## 7. Registration and ticket lifecycle

```mermaid
stateDiagram-v2
  [*] --> confirmed: register, a place is free
  [*] --> waitlisted: register, event full
  waitlisted --> confirmed: a confirmed ticket is cancelled<br/>(first in waitlistSeq order)
  confirmed --> cancelled: attendee or organizer cancels
  waitlisted --> cancelled: attendee or organizer cancels
  cancelled --> confirmed: register again, a place is free
  cancelled --> waitlisted: register again, event full
  confirmed --> checked_in: valid QR scanned at the door
  checked_in --> [*]
```

`checked_in` is not a separate status: it is a `confirmed` ticket whose
`checkedInAt` is set, and such a ticket can no longer be cancelled.
Registration, cancellation and promotion run in one transaction on the
event (`event-transaction.ts`): the confirmed counter and the waiting list
change together, so places are never oversold, even under concurrent
requests, and the waiting list is promoted strictly in order. Registering
twice returns the existing ticket (`200`) instead of a duplicate, thanks to
the unique `{event, attendee}` index. A cancelled or finished event refuses
registrations with `409 EVENT_CLOSED`. Contract:
[tickets-contract.md](tickets-contract.md) (ADR-037, ADR-038).

---

## 8. QR signing and check-in

```mermaid
sequenceDiagram
  autonumber
  participant Attendee as Attendee app
  participant API
  participant Staff as Staff app (scanner)
  Attendee->>API: GET /tickets/:id/qr
  API->>API: ticket must be mine and confirmed
  API-->>Attendee: { qrToken } = Ed25519-signed JWT<br/>{ iss, typ, tid, eid, iat, exp = event end + grace }
  Attendee->>Attendee: draws the QR (black on white),<br/>keeps a copy in secure storage
  Staff->>Staff: camera reads the QR text
  Staff->>API: POST /events/:eventId/check-ins { qrToken, idempotencyKey }
  API->>API: verify signature, algorithm, issuer, type, expiry
  API->>API: tid and eid well formed, eid = this event (else WRONG_EVENT)
  API->>API: scanner is organizer or staff of the club
  API->>API: transaction: ticket confirmed, not checked in yet,<br/>set checkedInAt, insert the check-in
  API-->>Staff: 201 accepted, or 200 duplicate (same key),<br/>or 409 ALREADY_CHECKED_IN / TICKET_NOT_CONFIRMED
```

The QR code is a **signed token, not a trusted identifier**: anyone can read
it, nobody can forge one without the server's Ed25519 private key
(`QR_SIGNING_PRIVATE_KEY`, kept in the hosting platform's secrets). It
contains **no personal data**, only the ticket and event ids. Signature
validity is never enough on its own: the server always reads the live
ticket, so a cancelled ticket or a second scan is refused. Only the
attendee's own confirmed ticket gets a QR (`409 TICKET_NOT_CONFIRMED`
otherwise).

---

## 9. Offline check-in and synchronisation

```mermaid
sequenceDiagram
  autonumber
  participant Scanner as Staff app
  participant Outbox as Outbox (shared_preferences)
  participant API
  Scanner->>Outbox: save scan { idempotencyKey (UUID v4), qrToken,<br/>eventId, scannedAt } as pendingSync
  alt online
    Scanner->>API: POST /events/:eventId/check-ins
    API-->>Scanner: accepted / duplicate
    Scanner->>Outbox: mark synced
  else no network
    Scanner->>Outbox: stays pendingSync (visible count)
  end
  Note over Scanner,API: later, network is back: "Sync"
  Scanner->>API: POST /check-ins/sync { items (max 100) }
  API->>API: each item validated like an online scan,<br/>in arrival order (scannedAt kept for audit)
  API-->>Scanner: per item: accepted, duplicate,<br/>already_checked_in, rejected (reason) or retry
  Scanner->>Outbox: synced / conflict / rejected,<br/>retry keeps the SAME key
```

A scan is written to the device **before** any request, so it survives a
crash or a dead network. Each scan gets one UUID v4 idempotency key that is
reused on every retry; the unique index on `idempotencyKey` guarantees that
a scan sent twice is applied once, and the unique index on `ticket`
guarantees one check-in per ticket even when two phones scanned the same
QR offline (the second one gets `already_checked_in`, shown as a conflict).
The server always decides. The BLoC uses a droppable transformer for
captures and a restartable one for synchronisation.

---

## 10. Deployment

```mermaid
flowchart LR
  DEV["develop branch<br/>(GitHub)"] -- "auto deploy" --> RENDER["Render web service<br/>yorpass-api (Node 24, free plan)"]
  RENDER --> ATLAS[("MongoDB Atlas M0<br/>replica set, Paris")]
  NETLIFY["Netlify<br/>yorpass.netlify.app<br/>(Flutter web build)"] -- "HTTPS + CORS origin" --> RENDER
  APK["Android APK<br/>(GitHub release)"] -- HTTPS --> RENDER
```

The API runs on Render from the `develop` branch for now (the release will
move to `main`), with secrets set in the platform's environment, never in
the repository. MongoDB Atlas provides the replica set the API requires.
The web build is static and hosted on Netlify; the API accepts browser
calls from that origin only (`CORS_ORIGIN`). The free Render plan sleeps
after 15 minutes without traffic, so the first request after a pause takes
about a minute. Steps and variables: [deployment.md](deployment.md).
