# Explore Session — v1 Group Co-Gifting

**Classification:** Feature  
**Discovery:** COMPLETE — plan CONFIRMED; start-task Phase 3 complete (await QA)  
**Skill:** explore-task  
**Owner language:** español cotidiano (“en cristiano”); teléfono vs web primero; una carta O* a la vez  
**Base:** `origin/main` @ `249882f` (Merge PR #21 — Sprint B Activities Done)  
**Explore doc:** `/cursor/stores/bc-32a5179f-cc50-4940-94d7-70abc32641c4/docs/explore-v1-group-co-gifting.md`  
**Trello product name:** https://trello.com/c/ImT1i5VW (PENDING — never hard-code Spanish product name)  
**Technical id (placeholder):** `group_co_gifting` · UI copy key-backed (e.g. “Regalo compartido (temp)”)  
**Forbidden label:** never use «Cooperacha» in product UI or hard-coded domain/strings  
**Parallel:** Ñata visual / DesignTokens do not block; name card parked on Trello “Bloqueado y esperando decisiones”

## Opening triad

### What we know
- ROADMAP backlog #1 on `origin/main`: **v1 — Group Co-Gifting** — “Allow a reserver of an expensive item to invite 1 or more friends to chip in and share that reservation.”
- MVP gift stack already ships: secret reservation (one active/grace hold per item), 72h grace, dual-path gift Path 1/2, zero spoilers for recipient, unified unavailable for third parties, My Reservations, Block Wins cancels holds (`REQ-RES-*`, `REQ-GIFT-*`).
- Activities Sprint A+B Done: activity-scoped wishlists, reserves after seal, budget enforcement, SS=1 / open_gifting N, Path 1/2 + grace inside activities, cleanup on leave/cancel/Block Wins.
- Server authority + Hotwire + Flutter parity required for any shipped capability (`REQ-ARCH-001`, prefs).
- Owner locks already: product display name PENDING (Trello); replaceable placeholder only; neutral technical identifiers; no brittle Spanish i18n keys / enums / DB columns tied to final marketing name.
- Preferences: one O* card at a time; Spanish en cristiano; REQ-ID hard gate; DesignTokens later OK.

### What we know (continued locks)
- **O1A LOCKED** (owner 2026-11-28, America/Costa_Rica): first slice = **personal lists only**, **no amounts**, **no payments**, **activities out**. Reserver invites friends to join/share that reservation; app shows who is in; placeholder product name.
- **O2 hybrid LOCKED** (owner 2026-11-28, America/Costa_Rica): Reserver (María) invites first. She may **authorize** other *accepted* pool members to invite too. Invitees remain **only friends who already can see that list**. **No** special open invite link (unless a later card asks). Anti-stalking preserved.
- **O3B LOCKED** (owner 2026-11-28, America/Costa_Rica): Pool members see each other **and** a “regalo compartido” (placeholder) label **only inside the pool**. Third-party friends (Sofía) still see unified “no disponible”. Recipient (Ana) zero spoilers — no hold, no pool, no identities.
- **O4A LOCKED** (owner 2026-11-28, America/Costa_Rica): **Only María** (reservation owner) extends / cancels / Path 1 purchased→delivered. Accepted members see status (+ O3B label) but do not get those buttons. Path 2 (Ana marks received) closes the hold/gift and notifies the **pool** without revealing identities to Ana. Grace 72h stays on María’s reservation as today.
- **O5A LOCKED** (owner 2026-11-28, America/Costa_Rica): Member may **leave** freely (María’s reservation continues). Pending invite: accept/decline. María may **remove** member or cancel invite. Block Wins / unfriend / lost list-access removes that person from the pool. **María↔Ana** block/unfriend: cancel reservation (existing rule) **and dissolve** the pool. Ana never sees pool events.
- **O6A LOCKED** (owner 2026-11-28, America/Costa_Rica): **Full** co-gift notification catalog (invite / accept-decline / join-leave-remove / María extend-cancel-purchased-delivered / Ana received → pool / grace + auto-release → pool members) via inbox+email+push with prefs (`REQ-NOTIF-001`). **Ana never** gets pool alerts.
- **O7B LOCKED** (owner 2026-11-28, America/Costa_Rica): Optional anonymous thank-you from Ana fans out to **all accepted members still in the pool at confirm**; leavers before confirm do not receive it; Ana never sees identities (`REQ-GIFT-004`).
- **FC1B LOCKED** (owner 2026-11-28, America/Costa_Rica): Create pool + invite while reservation is `active` **or** `expired_grace`. Close inviting / dissolve on auto-release, cancel, or gift completion paths that end the hold.
- **ACCEPT parks LOCKED** (owner 2026-11-28, America/Costa_Rica): `REQ-COGIFT-*` family; soft max ~10 accepted; private reservation note María-only; product name placeholder until Trello; out = amounts, activities, open invite link, O4C, payments, email confirmation, Ñata retokenize.

### What we don't know (material)
- ~~none material~~ — Final check closed. Await **CONFIRM PLAN**.

### What we need to define
- Owner **CONFIRM PLAN** → then coordinator launches `start-task` on a **new worker** (this explore does not start it).

## Scope table (**O1A LOCKED**)

| IN this delivery | OUT |
| :--- | :--- |
| Personal lists + Secret Link: share one reservation via co-gift pool | Activity-scoped lists / co-gifting inside activities |
| Reserver invites first; may authorize accepted members to invite (O2 hybrid); invitees = friends with list access only | Special open invite link; strangers without list access |
| Pool members see roster + “regalo compartido” label (O3B); Sofía unavailable; Ana zero spoilers | Pledge amounts / money tracking; third-party “varios en el regalo” hint |
| Only María moves reservation + Path 1; Path 2 notifies pool anonymously to Ana (O4A) | Any-member Path 1 buttons; named “responsable de compra” |
| Leave free; María can remove; Block/unfriend cleans member; María↔Ana dissolves pool (O5A) | Member cannot leave alone; any leave cancels whole reservation |
| Full pool notification catalog; Ana never gets pool alerts (O6A) | Invite-only or roster-only notification slices |
| Thank-you fans out to accepted members still in pool at confirm (O7B) | Thank-you only to María; optional María re-share |
| Web + Flutter + Hotwire same capability | Real payment rails |
| Neutral `group_co_gifting` + temp UI copy | Final Spanish product name bake-in |
| Anchor to Reservation / GiftRecord / spoiler rules | Email confirmation; don’t-repeat; price-from-link; Ñata retokenize |

## Decision cards

### O1 — ¿Qué entra en esta primera entrega de regalo compartido? — **LOCKED A** (owner 2026-11-28, America/Costa_Rica)

Solo listas personales (+ Secret Link), sin montos, sin pagos; actividades fuera. Placeholder de nombre se mantiene.

### O2 — ¿Quién invita y quién puede entrar al regalo compartido? — **LOCKED hybrid** (owner 2026-11-28, America/Costa_Rica)

María (reserver) invita primero. Puede **autorizar** a otros miembros *aceptados* a invitar también. Solo amigos que **ya ven esa lista**. **Sin** enlace abierto especial (salvo carta futura). Anti-stalking intacto. (Mezcla de A+C; B rechazada por ahora.)

### O3 — ¿Qué ve cada persona cuando hay regalo compartido? — **LOCKED B** (owner 2026-11-28, America/Costa_Rica)

Grupo se ve entre sí + etiqueta “regalo compartido” (placeholder) solo para ellos. Sofía: “no disponible”. Ana: cero spoilers.

### O4 — ¿Quién mueve la reserva y el regalo cuando son varios? — **LOCKED A** (owner 2026-11-28, America/Costa_Rica)

Solo María mueve reserva + Path 1. Miembros ven estado (+ etiqueta O3B). Path 2 de Ana cierra y avisa al pool sin identidades. Gracia 72h sigue en la reserva de María.

### O5 — ¿Qué pasa si alguien se baja, rechaza o hay bloqueo? — **LOCKED A** (owner 2026-11-28, America/Costa_Rica)

Salida libre; María puede sacar; Block/unfriend limpia al afectado; reserva solo cae (y el pool se disuelve) si María↔Ana (u otras reglas ya existentes que cancelan el hold de María).

### O6 — ¿Qué avisos nuevos manda la app para el regalo compartido? — **LOCKED A** (owner 2026-11-28, America/Costa_Rica)

Catálogo completo del grupo + prefs. Ana nunca recibe avisos del pool.

### O7 — ¿La nota de gracias de Ana a quién le llega? — **LOCKED B** (owner 2026-11-28, America/Costa_Rica)

Gracias anónimas → todos los miembros aceptados que **seguían** en el pool al confirmar. Quien ya se había salido no la recibe. Ana sin identidades.

## Dark corners & pitfalls

- **Una reserva / un `user_id`:** el pool cuelga de la reserva de María; no crear holds paralelos (rompe el índice parcial).
- **Path 1 solo María (O4A) + avisos a todos (O6A):** miembros informados pero sin botones — UX debe dejar claro “María lleva la compra”.
- **Gracias fan-out (O7B) vs `gifter_id` único:** el `GiftRecord` sigue con un gifter (María); el fan-out de la nota es a membership snapshot al confirmar — no inventar N gifters en el modelo de regalo.
- **Auto-release / gracia:** al liberarse la reserva se disuelve o se vacía el pool (si no, miembros fantasma sobre ítem otra vez disponible).
- **Invitaciones pendientes al disolver:** cancelarlas en silencio o con aviso mínimo a invitados (sin spoiler a Ana).
- **Autorizar invitadores (O2):** si María saca a quien tenía `can_invite`, se pierde el poder; si María↔Ana disuelve, todo cae.
- **Secret Link sharees:** pueden ser invitados si ya ven la lista (O2); Block/unfriend/lost access los limpia (O5A).
- **Nombre de producto PENDING:** solo placeholder; no hornear español final en claves/columnas.
- **Ñata / DesignTokens:** no bloquean; retokenizar después.

### FC1 — ¿Hasta cuándo se puede armar / seguir invitando al regalo compartido? — **LOCKED B** (owner 2026-11-28, America/Costa_Rica)

Invitar en `active` y `expired_grace`. Cierra al auto-liberar / cancelar / completar el hold.

### ACCEPT parks — **LOCKED** (owner 2026-11-28, America/Costa_Rica)

| Park | Locked proposal |
| :--- | :--- |
| REQ-IDs | `REQ-COGIFT-001+` (+ touch `REQ-GIFT-004` / `REQ-NOTIF-001` as needed) |
| Max members | Soft server cap ~10 accepted (implementation risk) |
| Private reservation note | María-only |
| Product name | Placeholder until Trello ImT1i5VW |
| Out of scope | Amounts, activities, open invite link, O4C, payments, email confirmation, Ñata retokenize |

## Domain Model (Feature — required)

| Entity / concept | Responsibility | Notes |
| :--- | :--- | :--- |
| `GroupCoGift` (technical; UI via i18n placeholder) | One pool per personal `Reservation` (not activity) | Neutral table/code ids; never marketing Spanish baked in |
| `GroupCoGiftMembership` | pending / accepted / declined / removed / left; optional `can_invite` | O2 hybrid; friends + list access only |
| Membership snapshot @ thank-you | Who receives Ana’s note | Accepted members still in pool at confirm (O7B) |
| Pledge amount | Out (O1A) | Parked |
| `Reservation` / `GiftRecord` | Existing hold + Path 1/2; single `gifter_id` = reserver | Path 1 only reserver (O4A); fan-out thanks via membership |

**Invariants:**
- At most one active/grace reservation per item (unchanged PG partial unique).
- At most one open `GroupCoGift` per reservation.
- Personal lists only — refuse if wishlist has `activity_id` (O1A).
- Invite window: reservation `active` or `expired_grace` only (FC1B).
- Soft max ~10 accepted members (ACCEPT park).
- Recipient never sees hold / pool / identities (`REQ-RES-002`, `REQ-GIFT-004`).
- Third parties: unified unavailable; no “varios en el regalo” hint (O3B).
- Private reservation note: reserver-only (ACCEPT park).
- Block Wins / unfriend / lost list-access removes membership; reserver↔owner dissolves pool + existing hold cancel (O5A).
- Auto-release / cancel / hold completion dissolves pool + pending invites.
- Never use «Cooperacha» in UI or hard-coded domain strings.

**Value Objects / branded types (confirmed hands-off 2026-11-28):** `GroupCoGiftMembershipStatus`; `GroupCoGiftStatus` (`open`/`dissolved`); reuse `ReservationStatus` / `GiftStatus`; i18n keys for placeholder label (not enum values). Soft max constant `MAX_ACCEPTED_MEMBERS = 10`.

## Working notes

- Never use «Cooperacha» in UI or hard-coded domain strings.
- Placeholder UI: “Regalo compartido (temp)” via i18n keys that can change when Trello name lands.
- Technical slug: `group_co_gifting`.
- **O1A locked:** personal lists only; no amounts; activities out.
- **O2 hybrid locked:** reserver invites first; may authorize accepted members to invite; no open link; list-access friends only.
- **O3B locked:** in-pool roster + shared-gift label; Sofía unavailable; Ana zero spoilers.
- **O4A locked:** only María moves reservation + Path 1; Path 2 notifies pool; grace on María’s hold.
- **O5A locked:** leave free; María can remove; Block/unfriend cleans; María↔Ana dissolves pool + cancels hold.
- **O6A locked:** full pool notification catalog + prefs; Ana never gets pool alerts.
- **O7B locked:** thank-you to accepted members still in pool at confirm.
- **FC1B + ACCEPT parks locked.** Final check closed.
- Lock checklist 1.4 **PASS** — plan inserted; await **CONFIRM PLAN** (step 2.1).
- No application code in this skill; do not run `start-task` until owner confirms and a new worker is launched.

## Lock checklist (1.4)

| Check | Status |
| :--- | :--- |
| Opening triad recorded | OK |
| Classification Feature | OK |
| Domain Model populated | OK |
| Final check + dark corners | OK |
| Every open answered / deferred / risk | OK (FC1B + ACCEPT parks; outs parked) |
| Behaviour matrix | Project already has `docs/core/BEHAVIOUR_MATRIX.md` — no new offer |
| Plan excludes finish-branch / PR / remote review / QA / merge | OK (scanned) |
| verification: tdd — Feature has test-first steps | OK |

## Plan status

**CONFIRMED** (owner 2026-11-28, America/Costa_Rica). `start-task` Phase 3 complete on `cursor/v1-group-co-gifting-de3c`. Awaiting QA / finish-branch authorization.

<implementation_plan>
  <step id="1" status="complete">Write failing model/service specs for `GroupCoGift` + `GroupCoGiftMembership`: one open pool per personal Reservation; refuse activity-scoped wishlists; membership statuses; soft max ~10 accepted; neutral technical ids / placeholder i18n only (never «Cooperacha»). Trace [REQ-COGIFT-001], O1A, ACCEPT parks.</step>
  <step id="2" status="complete">Implement migrations + models until step 1 green.</step>
  <step id="3" status="complete">Write failing specs for invite/accept/decline/authorize-invite: reserver invites first; may set `can_invite` on accepted members; invitees must be friends with current list access; invite only while reservation `active` or `expired_grace` (FC1B); no open invite link. Trace [REQ-COGIFT-002], O2 hybrid, FC1B.</step>
  <step id="4" status="complete">Implement `GroupCoGiftService` (or equivalent) invite/authorize flows until step 3 green.</step>
  <step id="5" status="complete">Write failing specs for leave / reserver-remove / cancel-pending; Block Wins, unfriend, and lost list-access remove membership; reserver↔wishlist-owner block/unfriend dissolves pool and keeps existing hold-cancel behavior; auto-release/cancel/complete dissolves pool + pending invites. Trace [REQ-COGIFT-003], [REQ-BLOCK-001], O5A.</step>
  <step id="6" status="complete">Implement cleanup hooks (compose with existing reservation/block hooks) until step 5 green.</step>
  <step id="7" status="complete">Write failing specs for viewer payloads: pool members see roster + shared-gift placeholder label; third parties unified unavailable only; owner/recipient omit pool entirely; private reservation note stays reserver-only. Trace [REQ-COGIFT-004], [REQ-RES-002], [REQ-GIFT-002], O3B.</step>
  <step id="8" status="complete">Implement policies/serializers/batch maps until step 7 green.</step>
  <step id="9" status="complete">Write failing specs: only reservation owner mutates extend/cancel/Path 1 purchased→delivered; Path 2 received notifies pool without identities to owner; optional thank-you fans out to accepted members still in pool at confirm (snapshot); grace + auto-release notify pool members. Trace [REQ-COGIFT-005], [REQ-GIFT-001]..[004], [REQ-RES-006], O4A, O6A, O7B.</step>
  <step id="10" status="complete">Wire `ReservationService` / `GiftService` / grace job hooks until step 9 green.</step>
  <step id="11" status="complete">Write failing specs for full co-gift notification catalog + preference keys (invite/accept-decline/join-leave-remove/extend-cancel-purchased-delivered/received/grace/auto-release); recipient never receives pool events. Trace [REQ-NOTIF-001], [REQ-COGIFT-006], O6A.</step>
  <step id="12" status="complete">Implement co-gift notifier + prefs catalog until step 11 green.</step>
  <step id="13" status="complete">Write failing `/api/v1` request specs for create pool, invite, accept/decline, authorize invite, leave/remove, show pool on my reservation / item availability for members, gift/thank-you fan-out error shapes. Trace [REQ-ARCH-001], [REQ-COGIFT-001]..[006], [REQ-RES-004].</step>
  <step id="14" status="complete">Implement API controllers/serializers until step 13 green.</step>
  <step id="15" status="complete">Write failing Hotwire request/system specs: personal list / Secret Link / My Reservations parity for pool UI (label, roster, invite authorize, leave/remove); recipient views never leak pool; DesignTokens defaults OK. Trace [REQ-COGIFT-004], O3B, O2, O5A.</step>
  <step id="16" status="complete">Implement Hotwire surfaces until step 15 green.</step>
  <step id="17" status="complete">Write failing Flutter tests: same capability parity (pool create/invite/authorize/leave, member roster+label, Path 1 owner-only buttons, prefs for new events); headless/fakes only. Trace [REQ-MOB-001], [REQ-COGIFT-001]..[006].</step>
  <step id="18" status="complete">Implement Flutter feature until step 17 green (no Ñata retokenize).</step>
  <step id="19" status="complete">Update living docs for start-task truth only: SPEC `REQ-COGIFT-*` (+ thank-you/notif notes), API_CONTRACT, SYSTEM_ARCHITECTURE services, SCHEMA_REFERENCE, BEHAVIOUR_MATRIX planned rows — REQ-ID tags. Do not mark ROADMAP Group Co-Gifting Done in this plan.</step>
  <step id="20" status="complete">Run full backend RSpec + `flutter analyze` / `flutter test`; fix until green. End of start-task implementation scope.</step>
</implementation_plan>

## QA reviewer record — 2026-11-28 Group Co-Gifting (America/Costa_Rica)

**Delivery:** not posted

```
Wish List Community — Group Co-Gifting QA reviewer record
Branch: cursor/v1-group-co-gifting-de3c
When: 2026-11-28 America/Costa_Rica
Environment: cloud headless (Ruby via mise, Flutter 3.x, Postgres test DB, libvips)
Profile: docs/ai/qa_profile.md

Prerequisites: Flutter ready; Ruby/bundle ready; Postgres test DB ready; libvips ready; no staging seed needed.

Matrix:
| ID | tenant | role | surface | type | result |
| QA-CG-01 | default | reserver member | POST /api/v1/.../group_co_gifts + invite/accept | smoke | PASSED |
| QA-CG-02 | default | reserver member | Hotwire My Reservations create pool | smoke | PASSED |
| QA-CG-03 | default | reserver/member/owner/outsider | domain models + payloads O3B | functional | PASSED |
| QA-CG-04 | default | reserver + friends | invite/authorize FC1B O2 | functional | PASSED |
| QA-CG-05 | default | members | leave/remove/Block Wins dissolve O5A | functional | PASSED |
| QA-CG-06 | default | reserver + owner Path2 | Path1-only + thank-you fan-out O4A O7B | functional | PASSED |
| QA-CG-07 | default | pool members | notifier catalog excludes recipient O6A | functional | PASSED |
| QA-CG-08 | default | Flutter member | createGroupCoGift + parse roster [REQ-COGIFT-002/004] | functional | PASSED |
| QA-CG-09 | default | Flutter | flutter analyze + full flutter test | regression | PASSED (114, analyze clean) |
| QA-CG-10 | default | API/domain | full RSpec | regression | PASSED (609/0) |
| QA-CG-11 | default | es+en | placeholder locales; no Cooperacha in product strings | locale | PASSED |
| QA-CG-12 | owner device | member | real device / simulator UX | smoke | NOT RUN (deferred per prefs) |
| QA-CG-13 | live | n/a | live email/FCM | functional | NOT RUN (forbidden / deferred) |

Product bugs: none.
```



## Review disposition

- Code review pass 1 findings 1–10: FIXED (owner FIX all, 2026-11-28 America/Costa_Rica).

- Compliance pass 1 findings 1–4: FIXED (owner continue finish-branch, 2026-11-28 America/Costa_Rica).
