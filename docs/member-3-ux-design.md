# EventPass — App design (Member 3: App Lead, Product/UX)

Input for `docs/design.pdf` (Milestone 1), sections **1. Product** (journeys),
**4. App** (wireframes, navigation map, features and their blocs) and
**5. Architecture** (layers of one feature). It describes
`app/lib/features/{events,tickets,clubs,dashboard}`, merged one pull request
at a time:

| Part | Pull request | Status |
|------|--------------|--------|
| Events list: search, filter, paging, offline cache | #2 | merged |
| Dashboard endpoint (`GET /events/:eventId/dashboard`) | #3 | merged |
| Bottom navigation, My clubs, club page | #4 | merged |
| App design (this document) | #5 | merged |
| Event details, create / edit / cancel (organizer) | #7 | merged |
| Registration and My tickets (optimistic cancel) | #8 | merged |
| QR code on the ticket (Member 4's `/tickets/:ticketId/qr`) | #9 | merged |
| Dashboard screen + end-to-end contract test | #10 | merged |
| Scanner opened from the event (organizer, staff) + My tickets offline | #11 | merged |
| Expected data: tolerant `ticket.event`, "already registered", optional event fields | #12 | merged |
| Event details: places refreshed after registering, "This event is over", opens offline from a list | #13 | merged |
| YorPass design: themes, icons, splash, Home "This week", ticket, Profile tab | #14 | merged |
| Final touches: photos by Skvazer and Floby, no emoji | this one | in review |

## 1. User journeys

The global role is `user` or `admin`; the **club role** (`organizer`, `staff`)
comes from the club memberships (`myRole` in the clubs API). One account can
be an attendee everywhere and an organizer of one club.

| Actor | Journey | Screens |
|-------|---------|---------|
| Attendee | Opens the app → browses / searches events → opens one → registers → sees "confirmed" or "waiting list, position N" → finds the ticket in *My tickets* → may cancel | Events → Event details → My tickets |
| Attendee (full event) | Registers on a full event → joins the waiting list → is promoted automatically when a place is freed (server) → the ticket shows *Confirmed* | Event details → My tickets |
| Organizer | *My clubs* → club → **New event** (form) → event details → **Edit** / **Dashboard** / **Cancel event** | My clubs → Club → Event form → Event details → Dashboard |
| Door staff | *My clubs* → club → event → **Scan tickets** (Member 4's scanner and offline check-in, opened for this event) | My clubs → Club → Event details → Scanner |
| Anyone offline | Opens the app without network → sees the last events list and *My tickets* saved on the phone, with an "Offline" banner and Retry → opens the saved QR code at the door | Events, My tickets → QR |

## 2. Navigation map

```
            ┌──────────┐  signed out   ┌─────────┐   ┌───────────┐
  start ───►│ /splash  │──────────────►│ /login  │◄─►│ /register │
            └────┬─────┘               └────┬────┘   └───────────┘
                 │ signed in                │ signed in
                 ▼                          ▼
  ┌───────────────── HomeShell (floating bar, 4 tabs) ─────────────────────┐
  │  /home  Home       /tickets  Tickets     /clubs  Clubs   /profile  Profile │
  └────┬────────────────────────┬───────────────────────────┬──────────────┘
       │ tap event              │ tap ticket                │ tap club
       ▼                        ▼                           ▼
  /events/:eventId  ◄───────────┤                     /clubs/:clubId
  details + Register            │ Show QR code        club + its events
       │                        ▼                          │
       │              /tickets/:ticketId/qr                │
       │              (QR shown at the door)               │
       │ organizer of the club                             │ organizer
       ├──► /events/:eventId/edit       (form)             └──► /clubs/:clubId/new-event (form)
       ├──► /events/:eventId/dashboard  (figures)
       │ organizer or door staff
       └──► /events/:eventId/check-in   (Member 4's scanner, event given by the route)
```

The route guard (`authRedirect`, Member 1) sends every signed-out user to
`/login`; it needs no change for these screens. Organizer actions are shown
only when `myRole == organizer`, and the API checks the role again on every
request (A7).

## 3. Wireframes (main screens)

```
┌ Events ─────────────[⎋]┐ ┌ ← Event ───────[▥][✎]┐ ┌ My tickets ────────────┐
│ [🔍 Search events    ✕] │ │ Jazz night            │ │ ┌────────────────────┐ │
│ (Upcoming only)         │ │ by Music Club         │ │ │Jazz night [Confirm.]│ │
│ ┌─────────────────────┐ │ │ ▶ Starts Mon 1 Dec 18h│ │ │Dec 1 · Main hall   │ │
│ │Jazz night [3 left]  │ │ │ ■ Ends   Mon 1 Dec 22h│ │ │          [Cancel]  │ │
│ │🕑 Dec 1 · 18:30     │ │ │ ⌖ Where  Main hall    │ │ └────────────────────┘ │
│ │⌖ Main hall          │ │ │ ⊞ Places 3 of 40 left │ │ ┌────────────────────┐ │
│ └─────────────────────┘ │ │ ───────────────────── │ │ │Open mic [Waiting]  │ │
│ ┌─────────────────────┐ │ │ About                 │ │ │Waiting list pos: 2 │ │
│ │Open mic [Full·wait] │ │ │ Programme, artists,   │ │ └────────────────────┘ │
│ └─────────────────────┘ │ │ dress code...         │ │                        │
│        ...  (scroll)    │ │ [   Register        ] │ │                        │
├─────────────────────────┤ ├───────────────────────┤ ├────────────────────────┤
│ Events  Tickets  Clubs  │ │ (organizer only)      │ │ Events  Tickets  Clubs │
└─────────────────────────┘ │ [ Cancel this event ] │ └────────────────────────┘
                            └───────────────────────┘
┌ ← New event ────────────┐ ┌ ← Dashboard ──────────┐ ┌ My clubs ──────────────┐
│ Title    [_____________]│ │ Jazz night · Dec 1    │ │ (M) Music Club         │
│ Location [_____________]│ │ ┌─────────┐┌─────────┐│ │     Concerts [Organizer]│
│ Starts   [Dec 1 18:00 📅]│ │ │Confirmed││Waiting  ││ │ (C) Chess Club         │
│ Ends     [Dec 1 22:00 📅]│ │ │ 38 / 40 ││   5     ││ │     [Door staff]       │
│ Places   [40__] empty=∞ │ │ └─────────┘└─────────┘│ │                        │
│ Description             │ │ │Checked in││Cancelled││ │                        │
│ [Programme, artists,   ]│ │ Attendance ▓▓▓▓░ 80 % │ │                        │
│ [dress code...         ]│ │ Registrations per day │ │                        │
│ [   Publish event     ] │ │ ▁▃▇▅▂                 │ │                        │
└─────────────────────────┘ └───────────────────────┘ └────────────────────────┘
```

Every screen that loads data has four distinct states (F7): **loading**
(spinner, or a thin progress bar over data already shown), **empty** (icon +
sentence + what to do), **error** (message + **Retry**), **content**. Shared
views: `core/widgets/state_views.dart`.

## 4. Features and their blocs

| Feature | Bloc / Cubit | Events or methods | States | Transformer / technique |
|---------|--------------|-------------------|--------|--------------------------|
| Events list | `EventsBloc` | Started, Refreshed, SearchChanged, UpcomingToggled, NextPageRequested | one class + `status` (loading/success/failure), items, query, filter, page, `cachedAt`, failure | **debounce + restartable** (search), **droppable** (next page, refresh), **cache then network** (F9), stale answers ignored (`_version`) |
| Club page | `ClubCubit` + `EventsBloc(clubId)` | `load(clubId)` | Loading / Loaded(club) / Failure | same list bloc, restricted to one club, no cache |
| My clubs | `MyClubsCubit` | `load()` | Loading / Loaded(clubs) / Failure | Cubit: one action |
| Event details | `EventDetailCubit` | `load(id)`, `cancelEvent()` | Loading / Loaded(event, club, isCancelling, actionFailure) / Failure | role from `myRole` decides the organizer actions |
| Registration | `RegistrationCubit` | `register(eventId)` | Idle / Submitting / Done(ticket) / Failed | double tap ignored while submitting |
| My tickets | `MyTicketsBloc` | Started, Refreshed, NextPageRequested, CancelRequested | one class + status, tickets, `pendingCancelIds`, `cancelFailure`, `cachedAt` | **optimistic update with rollback** (F8), droppable paging, saved copy when offline |
| Ticket QR | `TicketQrCubit` | `load(ticketId)` | Loading / Loaded(qr) / Failure (`isNotConfirmed`) | network first, **saved copy in secure storage** when offline |
| Event form | `EventFormCubit` | `startCreate`, `startEdit`, `submit(draft)` | Loading / LoadFailure / Ready(initial, isSubmitting, failure) / Saved | client validation + **422 field errors under the fields** (F10) |
| Dashboard | `DashboardCubit` | `load(eventId)` | Loading / Loaded(dashboard, refreshFailure) / Failure | figures computed by one MongoDB aggregation (API) |
| Theme | `ThemeCubit` (one for the app) | `load()`, `select(preference)` | `ThemePreference` system / light / dark | applied at once, saved with shared_preferences |
| Splash | `SplashCubit` | `start`, `rotate`, `onAuthenticated` | message + next event title | clock, randomness and duration injected; no network (device cache) |

Bloc or Cubit? A **Bloc** when the transformer matters (search, paging,
concurrent cancellations); a **Cubit** for a single action (F2).

## 5. Layers of one feature (tickets)

```
presentation   MyTicketsPage ──events──► MyTicketsBloc ◄──states── (BlocConsumer)
                                             │ calls
domain         GetMyTickets / CancelTicket ──► TicketsRepository (contract)   Ticket (entity)
                                             ▲ implements          pure Dart: no Flutter, no Dio
data           TicketsRepositoryImpl ── guard() maps DioException → Failure (once)
                    ├─► TicketsRemoteDataSource ──► GET /tickets/me, DELETE /tickets/:id
                    └─► EventsRemoteDataSource  ──► GET /events/:id (event of each ticket)
core           shared Dio (Bearer + queued refresh), Result/Failure, get_it root, go_router
```

## 6. Accessibility and UX principles

- Status is never given by colour alone: every chip has a word (*Confirmed*,
  *Waiting list*, *Full · waiting list*, *Organizer*).
- Icon buttons have a `tooltip` (read by screen readers); progress bars have
  a semantic label and value (dashboard attendance).
- Touch targets: main buttons are 52 px high; Material 3 defaults elsewhere.
- Dates and times use the phone's language and 12/24 h setting
  (`MaterialLocalizations`).
- Destructive actions (cancel a registration, cancel an event) ask for
  confirmation and say what happens next ("your place goes to the first
  person on the waiting list").
- Errors say what happened and offer **Retry**; a failed refresh keeps the
  data on screen (snackbar) instead of replacing it with an error.
- Offline: the last events list and *My tickets* stay readable, with the
  time they were saved; the QR code of a ticket stays available at the door
  (saved copy, labelled). Saved tickets are per user (another account on the
  same phone never sees them).
- The QR code is always black on white with a quiet zone (readable by the
  scanner in dark mode) and has a screen-reader label.

## 6 bis. Visual design (YorPass)

The app is named **YorPass** (the Dart package keeps its technical name
`eventpass`). Mood: concerts at night, deep dark background with soft pink
and purple glows, big photos, very rounded cards, pink-to-purple gradient on
the main actions. Light and dark themes, System by default (Profile tab or the
theme button on Home).

| Piece | Where | Rule |
|-------|-------|------|
| Palette | `core/theme/app_colors.dart` | the ONLY file with brand colours; provisional values marked `PROVISIONAL`; every text pair tested at 4.5:1 or more |
| Themes | `core/theme/app_theme.dart` | light + dark from the palette, Poppins bundled, 52 px buttons, radii 16 to 24 |
| Background | `core/theme/app_background.dart` | two static glows; drawn under every page by the page transition |
| Icons | `core/widgets/app_icon.dart`, `assets/icons/` | official Phosphor SVG (MIT); regular at rest, filled + gradient for the active tab |
| Motion | `core/widgets/motion.dart`, `core/theme/app_spacing.dart` | 150 to 300 ms; cards grow on hover and sink on press, lists appear in a cascade, the event picture flies to the details (Hero), "This week" auto-advances; all of it off when the phone asks to remove animations |
| Pictures | `assets/images/events/`, `docs/credits.md` | `posterUrl` when the API sends it, otherwise a local concert photo (Floby, and photos by Skvazer used with his permission) chosen from the event id (stable), otherwise the gradient |
| Ticket | `tickets/presentation/pages/ticket_qr_page.dart` | paper ticket (two notches, dashed line), holder name, status in words; the QR stays black on white with its quiet zone in BOTH themes |
| Splash | `features/splash/` | brand gradient, logo, random sentence every 1.5 s (French phone: French), at least 2.5 s or a tap, then leaves once the session is known |

Screens: Home (logo, greeting, search, "This week" swipeable cards with dots,
all events as picture cards), event details (big picture, info in gradient
bubbles, main button fixed at the bottom), Tickets (cards with a thumbnail),
Clubs, Profile (initials, e-mail, theme, sign out). Not added on purpose
(absent from the API or out of scope): prices, paid booking, location of the
user, profile photo, nearby events, maps, calendar, notifications, favourites,
messages, seats, ticket download. No button does nothing.

## 7. Requests to other members

Field names below are **proposed, to confirm with the owner of the API**
(Member 2 for events and tickets). The app is ready for each of them already:
it reads the field when it is present and hides it (or falls back) when it is
missing, `null` or wrongly typed, so nothing changes on screen until the API
sends it. Nothing is invented: a missing field is never replaced by a fake
value.

| To | Request | Why | What the app does meanwhile | Status |
|----|---------|-----|------------------------------|--------|
| Member 2 | Embed the **complete event** in each ticket of `GET /tickets/me` (`ticket.event`, same shape as `toEventDto`) | *My tickets* loads one event per distinct ticket today (max 20 calls per page) | loads each event by `eventId`; an embedded event that is incomplete (e.g. a summary) or of another id is **ignored**, never a crash | proposed, to confirm |
| Member 2 | Filter `GET /tickets/me?eventId=` | event details show "You are registered" before tapping | the app already sends `eventId` as a hint but **checks `ticket.eventId` itself** (today the query schema drops the parameter, so all my tickets come back); nothing found = the Register button stays, never "not registered" | proposed, to confirm |
| Member 2 | Optional event fields `posterUrl`, `guests`, `dressCode`, `category` (below) | richer event page; poster = *File and image upload* advanced feature (+2 bonus) if uploaded by the app | read-only: each one hidden while absent; kept in the offline copy | proposed, to confirm (team decision) |
| Member 4 | `GET /tickets/:ticketId/qr` | QR code on the ticket screen | — | done (#6), shown in the app since #9 |
| Member 1 | Offline start: when a token is stored and `GET /auth/me` fails with a **network** error, stay signed in with the last known user instead of `Unauthenticated` | today an app started without network goes to the login page, so the saved events, *My tickets* and QR codes (F9) are only usable if the app was already open | nothing (auth is Member 1's code) | proposed, to confirm |

The details for Member 2, in French, with the API files to change and the
tests: [contrat-pour-jonathan.md](contrat-pour-jonathan.md).

### Expected JSON (proposed names)

Ticket of `GET /tickets/me` with the event embedded (optional):

```json
{
  "id": "6b0ad6640251b85dba96e944",
  "eventId": "6b08b33637791ad100efa67d",
  "clubId": "6b08b33637791ad100efa679",
  "status": "confirmed",
  "waitlistPosition": null,
  "createdAt": "2026-11-28T13:25:56.473Z",
  "confirmedAt": "2026-11-28T13:25:56.467Z",
  "cancelledAt": null,
  "checkedInAt": null,
  "event": {
    "id": "6b08b33637791ad100efa67d",
    "clubId": "6b08b33637791ad100efa679",
    "title": "Jazz night",
    "description": "Live band",
    "location": "Main hall",
    "startsAt": "2026-12-01T18:00:00.000Z",
    "endsAt": "2026-12-01T22:00:00.000Z",
    "capacity": 40,
    "confirmedCount": 38,
    "seatsLeft": 2,
    "status": "published",
    "createdAt": "2026-11-20T10:00:00.000Z"
  }
}
```

Event (`toEventDto`) with the optional fields:

| Field | Type | Example | When absent, `null`, blank or wrong type |
|-------|------|---------|-------------------------------------------|
| `posterUrl` | string (http or https URL) | `"https://cdn.example.com/jazz.jpg"` | no image; any other scheme (`file:`, `data:`, `javascript:`) is refused |
| `guests` | array of strings | `["DJ Kora", "The Strings"]` | no "Guests" row; blank or non-string items are dropped |
| `dressCode` | string | `"All white"` | no "Dress code" row |
| `category` | string | `"Concert"` | no category chip |

Read by `CampusEventModel.fromJson` / `tryFromJson`
(`app/lib/features/events/data/models/campus_event_model.dart`) and
`TicketModel.fromJson` (`app/lib/features/tickets/data/models/ticket_model.dart`);
tests: `campus_event_model_test.dart`, `ticket_model_test.dart`,
`tickets_repository_impl_test.dart`, `registration_cubit_test.dart`,
`event_extra_info_test.dart`.

## 8. What is still missing for `docs/design.pdf`

The project book asks for a 6 to 10 page PDF (`docs/design.pdf`, Milestone 1).
This document already covers part 4 (wireframes, navigation map, features and
blocs) and the app half of part 5 (layers of one feature). Still to write, with
the team:

1. **Product**: the problem, the actors, and 10 to 20 user stories
   ("As a ... I want ... so that ..."), prioritised must / should / could
   (section 1 above gives the journeys to start from).
2. **Data model**: collections, fields, relationships, embed-versus-reference
   decisions with a reason, indexes (`docs/tickets-contract.md` has the
   tickets part).
3. **API**: endpoint table and authorization rules (`docs/api-conventions.md`
   and `docs/authorization.md` hold them; they only need to be copied in).
4. **Architecture**: one diagram of the whole system (app, API, MongoDB,
   hosting).
5. **Plan**: who does what, issue board link, risks.
6. Screenshots: `docs/screenshots/` does not exist yet.
