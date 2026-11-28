# Ce que l'appli attend de l'API (événements et billets)

**De :** Christelle (membre 3, appli)
**Pour :** Jonathan (membre 2, API événements et billets), **à confirmer**
**Statut de chaque point :** proposé, à confirmer ensemble (les noms de champs aussi)

## En bref

Côté appli, **tout est déjà prêt** (PR #12 et la PR suivante). L'appli lit
chaque champ ci-dessous **s'il est présent** et le **cache s'il est absent**,
`null`, vide ou d'un mauvais type. Aujourd'hui l'API ne les envoie pas, donc
rien ne change à l'écran ; dès que l'API les enverra, ils s'afficheront **sans
autre modification de l'appli**.

Ce document dit, point par point, ce que l'appli lit, ce qu'elle affiche en
attendant, et ce qu'il resterait à faire côté API. Rien n'est imposé : on
choisit ensemble ce qu'on garde et qui le fait.

Rappel de la règle d'équipe : « Toute modification d'un endpoint ou d'un
modèle est annoncée aux autres membres. »

---

## 1. L'événement complet dans chaque billet de `GET /tickets/me`

| | |
|---|---|
| Endpoint | `GET /api/v1/tickets/me` (aussi utile, mais pas nécessaire, sur `POST /events/:eventId/registrations` et `GET /tickets/:ticketId`) |
| Champ | `event` dans chaque billet |
| Type | objet, **exactement la même forme que `toEventDto`** (`api/src/modules/events/event.model.ts`) |
| Obligatoire ? | non, optionnel |
| Statut | proposé, à confirmer |

**Attention : il faut l'événement complet, pas un résumé.** L'appli lit cet
objet avec le même code que `GET /events/:id`. Un objet limité à `title`,
`startsAt` et `location` est **ignoré** (il ne casse plus rien depuis la PR
#12, mais il ne sert à rien).

Exemple :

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

**Ce que l'appli fait quand il est absent (aujourd'hui) :** elle charge chaque
événement à part avec `GET /events/:id`, une seule fois par événement et en
parallèle (au plus 20 appels par page de billets). Un `event` incomplet ou
dont l'`id` n'est pas celui du billet est ignoré de la même façon.

**Pourquoi c'est utile :** My tickets passe de 1 + 20 requêtes à 1 seule.

**Fichiers et tests de l'appli qui le lisent :**
- `app/lib/features/tickets/data/models/ticket_model.dart` (`TicketModel.fromJson`)
- `app/lib/features/events/data/models/campus_event_model.dart` (`CampusEventModel.tryFromJson`)
- `app/lib/features/tickets/data/repositories/tickets_repository_impl.dart`
- tests : `ticket_model_test.dart` (absent, complet, incomplet, autre id),
  `tickets_repository_impl_test.dart`, `campus_event_model_test.dart`

**Ce que l'API devrait faire :**
- `toTicketDto` (`api/src/modules/tickets/ticket.service.ts`) : ajouter
  `event: toEventDto(evenement)`. Dans `listMyTickets`, charger les événements
  de la page **en une seule requête** (`Event.find({ _id: { $in: ids } })`)
  pour éviter une requête par billet.
- Modèle et schéma de validation : rien à changer (lecture seule).
- Autorisation : rien à changer (l'événement est déjà visible par tout
  utilisateur connecté).
- Tests : dans `api/test/tickets.test.ts`, vérifier que `ticket.event`
  existe et a la forme de `toEventDto`.
- Documentation : `docs/api-conventions.md`, ligne `ticket`.

---

## 2. Le filtre `GET /tickets/me?eventId=`

| | |
|---|---|
| Endpoint | `GET /api/v1/tickets/me?eventId=<id>` |
| Paramètre | `eventId` (query) |
| Type | identifiant MongoDB (24 caractères hexadécimaux) |
| Obligatoire ? | non, optionnel |
| Statut | **déjà fourni par l'API** (PR #16 de Jonathan) |

**À quoi il sert :** sur la page d'un événement, afficher « You are
registered » (ou « waiting list, position N ») dès l'ouverture, au lieu du
bouton Register.

**Ce que l'appli fait aujourd'hui :** elle envoie déjà `eventId` dans la
requête, mais comme **simple indice**. Depuis la PR #16,
l'API filtre réellement sur ce paramètre (avant, `listTicketsSchema` ne le
déclarait pas et Zod l'ignorait). L'appli **vérifie elle-même `ticket.eventId`**
dans la réponse. Si elle ne trouve rien, elle garde le bouton Register et ne
dit jamais « pas inscrit » (ce n'est pas grave : s'inscrire deux fois renvoie
le billet existant, réponse 200). Une fois le filtre ajouté côté API, la
réponse sera exacte même pour quelqu'un qui a plus de 20 billets.

**Fichiers et tests de l'appli :**
- `app/lib/features/tickets/data/datasources/tickets_remote_data_source.dart` (`fetchMyTickets(eventId:)`)
- `app/lib/features/tickets/data/repositories/tickets_repository_impl.dart` (`findMyTicketForEvent`)
- `app/lib/features/tickets/presentation/cubit/registration_cubit.dart` (`checkExisting`)
- tests : `tickets_repository_impl_test.dart` (filtre respecté, filtre
  ignoré), `registration_cubit_test.dart`, et le test de contrat
  `member3_flows_api_contract_test.dart` (exécuté contre l'API locale : OK)

**Ce que l'API devrait faire :**
- Schéma : `listTicketsSchema` (`api/src/modules/tickets/ticket.schemas.ts`),
  ajouter `eventId: objectIdSchema.optional()` (un id invalide → 422).
- Service : `listMyTickets`, ajouter `event: eventId` au filtre quand il est
  présent (l'index unique sur `event` + `attendee` couvre cette requête).
- Autorisation : rien à changer (le filtre garde `attendee: actor.id`, on ne
  voit que ses propres billets).
- Tests : filtre sur un événement, id invalide → 422, billets d'un autre
  utilisateur jamais renvoyés.
- Documentation : `docs/api-conventions.md`, ligne `GET /tickets/me`.

---

## 3. Champs optionnels de l'événement

Proposés pour une page d'événement plus riche. **Décision d'équipe à prendre
d'abord.** L'affiche, si l'appli la téléverse elle-même, compterait comme la
fonctionnalité avancée « File and image upload » (+2 en bonus), mais ce serait
un travail à part.

| Champ | Type | Exemple | Ce que l'appli affiche s'il est absent, `null`, vide ou mal typé |
|-------|------|---------|-------------------------------------------------------------------|
| `posterUrl` | chaîne, adresse `http` ou `https` | `"https://cdn.example.com/jazz.jpg"` | pas d'image ; toute autre adresse (`file:`, `data:`, `javascript:`) est refusée |
| `guests` | liste de chaînes | `["DJ Kora", "The Strings"]` | pas de ligne « Guests » ; les éléments vides ou non textuels sont retirés |
| `dressCode` | chaîne | `"All white"` | pas de ligne « Dress code » |
| `category` | chaîne | `"Concert"` | pas d'étiquette de catégorie |

Statut des quatre : **proposé, à confirmer**.

Exemple d'événement (`toEventDto`) avec ces champs :

```json
{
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
  "createdAt": "2026-11-20T10:00:00.000Z",
  "posterUrl": "https://cdn.example.com/jazz.jpg",
  "guests": ["DJ Kora", "The Strings"],
  "dressCode": "All white",
  "category": "Concert"
}
```

**Côté appli aujourd'hui :** lecture seule. Les champs s'affichent sur la page
de détail quand ils sont présents et restent dans la copie hors ligne. Il n'y a
**pas** de champ de saisie dans le formulaire tant que l'API ne les accepte pas.

**Fichiers et tests de l'appli :**
- `app/lib/features/events/domain/entities/campus_event.dart`
- `app/lib/features/events/data/models/campus_event_model.dart` (`fromJson`, `toJson`)
- `app/lib/features/events/presentation/widgets/event_extra_info.dart`
- tests : `campus_event_model_test.dart` (absents, présents, mal typés,
  adresse d'affiche refusée, copie hors ligne), `event_extra_info_test.dart`

**Ce que l'API devrait faire :**
- Modèle Mongoose (`event.model.ts`) : quatre champs optionnels, avec une
  longueur maximale (par exemple 120 caractères, 10 invités au plus).
- Schémas Zod (`event.schemas.ts`) : `createEventSchema` et
  `updateEventSchema` ; pour `posterUrl`, n'accepter que `https`.
- DTO : `toEventDto`, renvoyer les champs (absents ou `null` s'ils ne sont pas
  remplis).
- Autorisation : rien de nouveau (seul l'organisateur du club crée ou modifie
  un événement).
- Tests : création et modification avec ces champs, valeurs invalides → 422.
- Ensuite seulement, j'ajoute les champs de saisie au formulaire de l'appli.

---

## Récapitulatif

| # | Élément | Statut | Côté appli |
|---|---------|--------|------------|
| 1 | `event` complet dans les billets | proposé, à confirmer | prêt, repli : chargement séparé |
| 2 | filtre `?eventId=` sur `/tickets/me` | **fourni (PR #16)** | prêt ; l'appli garde sa vérification de `ticket.eventId` |
| 3 | `posterUrl`, `guests`, `dressCode`, `category` | proposé, décision d'équipe | prêt, repli : masqués |

Une question, ou un nom de champ à changer ? Dis-le-moi avant de coder, et
j'adapte l'appli.

Christelle
