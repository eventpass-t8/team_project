# Team and contributions

YorPass was built by a team of four for the *Advanced Mobile Development*
course (project T8, "EventPass"). This page separates two things on
purpose: the **responsibility** each member had in the team plan, and what
the **Git history** of `develop` shows. Every pull request listed here is
public on GitHub; the evidence was read from `git log`, `git log --author`
and the pull request list, not from memory.

## Team

| Member | GitHub | Planned responsibility |
|--------|--------|------------------------|
| Member 1 | [TaniaW777](https://github.com/TaniaW777) | Team lead; API foundation, authentication, users, clubs and memberships; Flutter foundation (architecture, DI, routing, API client, auth screens) |
| Member 2 | [jonathan-onjd](https://github.com/jonathan-onjd) | API lead for events, registration, capacity, waiting list and tickets |
| Member 3 | [christelle-dehoumon](https://github.com/christelle-dehoumon) | App lead, product and UX; Flutter screens for events, tickets and the organizer dashboard |
| Member 4 | [Dgkhl](https://github.com/Dgkhl) | Quality lead; signed QR codes, check-in, offline synchronisation, CI and release |

```mermaid
flowchart TB
  Y[YorPass] --> M1["Member 1<br/>foundation, auth, clubs"]
  Y --> M2["Member 2<br/>events, registration, tickets"]
  Y --> M3["Member 3<br/>app screens, UX, dashboard"]
  Y --> M4["Member 4<br/>QR, check-in, offline"]
  M1 --> API1["api: auth, users, clubs, shared, events/tickets (PR #1)"]
  M1 --> APP1["app: core, auth"]
  M2 --> API2["api: tickets ?eventId filter, tests, contract (PR #16)"]
  M3 --> APP3["app: events, tickets, clubs, dashboard,<br/>settings, splash, design system"]
  M3 --> API3["api: dashboard module (PR #3)"]
  M4 --> API4["api: checkins + QR (PR #6)"]
  M4 --> APP4["app: check_in (PR #6)"]
```

## What the Git history shows

| Member | Pull requests | Main changes (repository evidence) |
|--------|---------------|------------------------------------|
| Member 1 | [#1](https://github.com/eventpass-t8/team_project/pull/1) | API foundation (`app.ts`, config, shared middleware, error handling, logging), `auth` (Argon2id, JWT, refresh rotation, rate limit), `users`, `clubs` and memberships with transactions; the `events` and `tickets` modules (registration, capacity, waiting list, tickets) and the integration contract for check-ins; Flutter foundation (Clean Architecture, get_it, go_router guard, Dio + AuthInterceptor, secure token storage, login and register); CI workflow; most ADRs and the API documentation. Merged all sixteen pull requests (#1 to #16). |
| Member 2 | [#16](https://github.com/eventpass-t8/team_project/pull/16) | Optional `eventId` filter on `GET /tickets/me` (schema, service, index notes), new tests in `events.test.ts` and `tickets.test.ts`, updates to `api-conventions.md`, `tickets-contract.md` and `traceability.md`. |
| Member 3 | [#2](https://github.com/eventpass-t8/team_project/pull/2) to [#5](https://github.com/eventpass-t8/team_project/pull/5), [#7](https://github.com/eventpass-t8/team_project/pull/7) to [#15](https://github.com/eventpass-t8/team_project/pull/15) | Events list (search, filter, paging, offline cache), the `dashboard` API module (one `$facet` aggregation), My clubs and club pages, event details and organizer forms, registration and My tickets (optimistic cancellation), the ticket QR code with an offline copy, the dashboard screen, the scanner entry from the event page, tolerant parsing of expected API data, the YorPass design (themes, icons, splash, Home, ticket, profile, launcher icons), the UX design document and the documentation for Member 2. Also set up the online demo environment (Render, Atlas, Netlify). |
| Member 4 | [#6](https://github.com/eventpass-t8/team_project/pull/6) | `checkins` API module: Ed25519-signed QR tokens, online check-in, offline sync endpoint, check-in bundle, idempotency, and their tests (`qr-service.test.ts`, `checkin-service.test.ts`); the Flutter `check_in` feature: camera scanner, durable outbox, sync states and their tests. |

### Reading this table fairly

* The `events` and `tickets` API modules, planned as Member 2's scope, were
  committed in pull request #1 under Member 1's account, as part of the
  initial foundation (see [member-1-handover.md](member-1-handover.md),
  section 2). Member 2's own pull request (#16) extends those modules.
* Several members touched other members' files during integration: for
  example Member 3 connected Member 4's scanner to the event page and
  changed its icons, and resolved the merge conflicts of #6 (commit
  `ce9a345`) before it was merged. Such changes are integration work, not authorship of the feature.
* Commit counts are not a measure of effort: some pull requests are a single
  large commit, others several small ones. They are therefore not
  reported here.

## How we worked

```mermaid
flowchart LR
  F["feature/memberN-... branch<br/>(from develop)"] --> PR["Pull request to develop"]
  PR --> CI{"CI: API typecheck + tests,<br/>app format + analyze + tests"}
  CI -- green --> REV{"Review: 1 approval<br/>by another member"}
  REV -- approved --> D[develop]
  D -- "release (planned)" --> M[main]
```

* **Branches**: one branch per feature, created from `develop`; pull
  requests target `develop`, never `main` (team rule since the first pull
  request). `main` receives the release.
* **Protection**: `develop` and `main` require a green CI, one approving
  review by someone other than the last pusher, an up-to-date branch and
  resolved conversations; force pushes and deletions are blocked. These
  rules were added after pull request #3; the first pull requests were
  merged before they existed.
* **Shared contracts**: modules owned by different members meet through
  written contracts before code: the API conventions, the authorization
  contract (`assertClubRole`), the ticket and check-in contract
  ([tickets-contract.md](tickets-contract.md)) and the list of data the app
  expects from the API ([contrat-pour-jonathan.md](contrat-pour-jonathan.md)).
* **Repository**: the code moved from a personal repository to the
  `eventpass-t8` organisation so that several members could administer it
  and the instructor could follow it with read access.
