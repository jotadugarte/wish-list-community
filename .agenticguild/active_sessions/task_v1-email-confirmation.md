# Explore Session — v1 Email confirmation

**Skill:** explore-task  
**Classification:** Feature  
**Repo:** jotadugarte/wish-list-community  
**Base:** `origin/main` @ `70c4b7a` (Merge PR #24 — don't-repeat last year gift)  
**Started:** 2026-11-28 (America/Costa_Rica)  
**Resumed:** 2026-12-06 (America/Costa_Rica) — session file recreated from durable explore doc; **O1 LOCKED C** (Ceci / Trello 2026-12-05 CR)  
**Status:** start-task **Phase 3 COMPLETE** (hands-off). All 12 steps green. Rebased onto `origin/main` @ `c1bfd61` (#26 naming + gem bumps). Head after rebase: see git. Local post-rebase: RSpec 675/0, flutter analyze clean, flutter test 130/0. PR #28 Ready — do not merge from worker; coordinator merges when CI green.
**Durable explore doc:** `/cursor/stores/bc-32a5179f-cc50-4940-94d7-70abc32641c4/docs/explore-v1-email-confirmation.md`  
**Owner language:** español cotidiano (“en cristiano”); teléfono vs web primero; una carta O* a la vez; A/B/C cortos.  
**Paridad:** web (Hotwire) + Flutter — misma capacidad.  
**Trello:** https://trello.com/b/AREElXrP/estatus-amanee-app · O1 card https://trello.com/c/Z0WcThPR  
**Paralelo:** naming + visual tokens / DesignTokens — no bloquean este explore.  
**Out of band:** no app code; no start-task; no git commit/push/PR for explore.

## Opening triad

### What do we know?
- ROADMAP Backlog: **v1 — Email confirmation** (sin balas de detalle).
- Hoy signup web/API → **sesión inmediata**; no hay `confirmed_at` en `users`.
- Ya existe mail de notificaciones (`NotificationMailer`); reset de contraseña es stub anti-enumeración (siempre 200, no manda correo real).
- Auth dual (cookie web + bearer API), términos, rate limits, email privado, locale — ya en SPEC.
- Prefs: español en cristiano; una O* a la vez; paridad web+app; start-task hands-off después.
- **O1 LOCKED C** (Ceci, Trello 2026-12-05, America/Costa_Rica; owner Jesús chose D parallel with naming/tokens): “Mitad: entras pero sin lo social hasta confirmar.” Card https://trello.com/c/Z0WcThPR
- **O2 LOCKED A** (owner Jesús via coordinator, 2026-12-06 America/Costa_Rica): Listas tuyas sí; gente no — no buscar, no amistad, no actividades hasta confirmar. Paridad teléfono + web.
- **O3 LOCKED A** (owner Jesús via coordinator, 2026-12-06 America/Costa_Rica): Cuentas ya existentes = ya confirmadas; candado social solo para registros nuevos.
- **O4 LOCKED A** (owner Jesús via coordinator, 2026-12-06 America/Costa_Rica): El enlace abre la web, confirma; al volver a la app ya tiene lo social. Un solo camino web.
- **O5 LOCKED A** (owner Jesús via coordinator, 2026-12-06 America/Costa_Rica): Botón “Reenviar correo” a la vista en app y web, con freno entre envíos (rate limit).
- **O6 LOCKED A** (owner Jesús via coordinator, 2026-12-06 America/Costa_Rica): Solo confirmación de correo; password reset sigue stub anti-enumeración (sin correo real).
- **O7 LOCKED A** (owner Jesús via coordinator, 2026-12-06 America/Costa_Rica): Pantalla web corta de éxito + botón claro tras confirmar.

### What don't we know?
- ~~Material product O*~~ — closed. Final-check **ACCEPT all** locked. REQ-AUTH-004 in plan.

### What do we need to define?
- ~~CONFIRM PLAN~~ — **done**. Coordinator launches `start-task` on a separate worker (not this explore).

## Classification
**Feature**

## Scope fence (in progress)
**In (O1C…O7A):** Registros nuevos: listas/regalos sí; hasta confirmar **no** buscar / amistad / actividades. Viejos = confirmados. Enlace **web** → pantalla corta de éxito + botón. Reenviar a la vista + rate limit. Sin password-reset real. Paridad teléfono/web. Trace **[REQ-AUTH-004]**.
**Out:** O1A/B; O2B/C; O3B/C; O4B/C; O5B/C; O6B/C; O7B/C; reset real; deep-link confirm a app; naming/DesignTokens; finish-branch/PR/QA (post start-task).

## Domain Model
_(Feature — firm; O1C…O7A + FC1–FC7 **ACCEPT all** locked 2026-12-06 America/Costa_Rica; **CONFIRMED** for start-task Step 3.0 hands-off 2026-12-06 America/Costa_Rica)_

| Entity / VO | Responsibility | Invariants |
| :--- | :--- | :--- |
| **User.email_confirmed_at** | Moment the address was confirmed (nil = unconfirmed new signup) | O3A backfill: existing rows get non-nil on migrate; new signups start nil until confirm |
| **EmailConfirmationToken** (VO / signed link) | Opaque one-time (or expiring) token in the email link | Web-only redeem path (O4A); invalid/expired → friendly failure; already confirmed → idempotent success |
| **EmailConfirmationMailer** | Sends signup + resend confirmation mail | Resend rate-limited (O5A); no password-reset mail in this delivery (O6A) |
| **SocialAccessGate** | Server authority: deny search / friendships / activities until confirmed | Applies to API + Hotwire; lists/items/profile/settings allowed; safety (block/report) stays allowed (FC7 risk) |
| **ConfirmationSuccessPage** | Hotwire short success + clear CTA (O7A) | No auto-login magic required; app picks up social on next authenticated request |

**Branded types:** reuse `EmailAddress`; do not expose email in public/friend payloads (existing REQ-USER-001).

## Decision log

### O1 — ¿Puedes usar la app/web antes de confirmar el correo? — **LOCKED C**
**Locked 2026-12-05 (America/Costa_Rica)** — Ceci en Trello https://trello.com/c/Z0WcThPR; relay coordinator; owner Jesús confirmó continuar (opción D: paralelo con naming + visual tokens).

- ~~A Suave: entras igual; el correo solo se marca si confirmas.~~
- ~~B Candado: no entras hasta tocar el enlace; cuentas viejas = ya confirmadas.~~
- **C Mitad: entras pero sin lo social hasta confirmar.** ← **LOCKED**

### O2 — ¿Qué es “lo social” que se queda cerrado hasta confirmar? — **LOCKED A**
**Locked 2026-12-06 (America/Costa_Rica)** — owner Jesús via coordinator.

- **A Listas tuyas sí; gente no.** Crear listas y regalos OK. Hasta confirmar: no buscar, no amistad, no actividades. ← **LOCKED**
- ~~B Casi solo “tu cuenta en casa”.~~
- ~~C Listas + enlace secreto sí; red social no.~~

### O3 — ¿Qué pasa con las cuentas que ya existen? — **LOCKED A**
**Locked 2026-12-06 (America/Costa_Rica)** — owner Jesús via coordinator.

- **A Cuentas viejas = ya confirmadas.** Candado social solo para registros nuevos. ← **LOCKED**
- ~~B Todos tienen que confirmar, también los viejos.~~
- ~~C Viejos siguen un tiempo; luego sí hay que confirmar.~~

### O4 — ¿Qué pasa cuando tocas el enlace del correo? — **LOCKED A**
**Locked 2026-12-06 (America/Costa_Rica)** — owner Jesús via coordinator.

- **A Abre la web, confirma, y al volver a la app ya tiene lo social.** ← **LOCKED**
- ~~B Intenta abrir la app en el teléfono; si no, la web.~~
- ~~C Solo marca el correo; tú vuelves solo.~~

### O5 — ¿Cómo reenvías el correo de confirmación? — **LOCKED A**
**Locked 2026-12-06 (America/Costa_Rica)** — owner Jesús via coordinator.

- **A Botón “Reenviar” a la vista en app y web, con rate limit.** ← **LOCKED**
- ~~B Solo desde Ajustes / perfil.~~
- ~~C Sin reenvío en esta entrega.~~

### O6 — ¿Esta entrega también manda el correo de “olvidé mi contraseña”? — **LOCKED A**
**Locked 2026-12-06 (America/Costa_Rica)** — owner Jesús via coordinator.

- **A Solo confirmación de correo; reset sigue stub.** ← **LOCKED**
- ~~B Confirmación + correo real de “olvidé mi contraseña” juntos.~~
- ~~C Confirmación ahora; reset solo a medias.~~

### O7 — ¿Qué ves en la web justo después de confirmar? — **LOCKED A**
**Locked 2026-12-06 (America/Costa_Rica)** — owner Jesús via coordinator.

- **A Pantalla corta de éxito + botón claro.** ← **LOCKED**
- ~~B Te deja ya dentro en la web.~~
- ~~C Solo un “ok” mínimo.~~

## Dark corners & pitfalls

### Final check (Phase 1.3) — **ACCEPT all LOCKED** (owner Jesús via coordinator, 2026-12-06 America/Costa_Rica)
- **FC1 — Cambiar el correo después:** Hoy no hay flujo de “cambiar email”. **ACCEPT RISK:** fuera de esta entrega; si se agrega después, deberá re-exigir confirmación.
- **FC2 — Enlace vencido / inválido / ya usado:** **ACCEPT RISK:** pantalla web amable de error; si ya estaba confirmado, mensaje de éxito idempotente (no romper).
- **FC3 — Enlace secreto con cuenta sin confirmar:** O2A = listas tuyas sí. **ACCEPT RISK:** puedes armar listas y su enlace secreto; buscar/amistad/actividades siguen cerrados. Reservar en lista ajena vía Secret Link queda permitido si ya estabas logueado (comportamiento actual), no abre el candado social.
- **FC4 — Co-regalo de grupo sin confirmar:** Toca a otras personas. **ACCEPT RISK:** tratar create/invite de co-regalo como bloqueado igual que lo social hasta confirmar.
- **FC5 — SMTP / correo no llega en staging:** **ACCEPT RISK:** ops; UI de reenvío (O5A) mitiga; no bloquea el plan TDD (test mailers).
- **FC6 — Seguridad del token:** **ACCEPT RISK:** signed/expiring token server-side; nunca poner el token crudo en logs; rate limit en confirm + resend.
- **FC7 — Bloquear / reportar sin confirmar:** **ACCEPT RISK:** seguridad primero — block y report siguen permitidos; search/friends/activities no.

## Implementation plan

<implementation_plan>
  <step status="complete" id="1">Write failing model/migration specs for `users.email_confirmed_at` (nullable datetime): new signups persist nil; O3A data migration sets `email_confirmed_at` for all existing kept users; `User#email_confirmed?` predicate. Trace [REQ-AUTH-004], O3A.</step>
  <step status="complete" id="2">Implement schema + User helpers until step 1 green — models/migration only.</step>
  <step status="complete" id="3">Write failing specs for confirmation token + mailer: signup (web + API) enqueues confirmation email for unconfirmed users; token redeem confirms (`email_confirmed_at` set); invalid/expired token fails friendly (FC2); already-confirmed redeem is idempotent success; password-reset endpoint remains anti-enumeration stub with **no** mail (O6A). Trace [REQ-AUTH-004], [REQ-AUTH-003], O4A, O6A, FC2, FC6.</step>
  <step status="complete" id="4">Implement EmailConfirmationMailer (or dedicated mailer), token generation/redeem service, and signup enqueue hooks until step 3 green.</step>
  <step status="complete" id="5">Write failing SocialAccessGate specs: unconfirmed user may manage own wishlists/items/profile/settings and may block/report (FC7); denied on user search, friendships (send/accept), and activities (create/join/board writes); confirmed and O3A-backfilled users unrestricted; co-gift create/invite denied while unconfirmed (FC4). Trace [REQ-AUTH-004], O1C, O2A, FC4, FC7.</step>
  <step status="complete" id="6">Implement SocialAccessGate and wire into API + Hotwire Pundit/controllers until step 5 green (server authority; clients never sole check).</step>
  <step status="complete" id="7">Write failing request specs: public web confirmation route redeems token → short success page + clear CTA (O7A); resend endpoint (API + Hotwire) rate-limited and visible-path covered; unconfirmed API gets deterministic 403/422 on gated social routes with stable error key. Trace [REQ-AUTH-004], [REQ-ARCH-001], O4A, O5A, O7A.</step>
  <step status="complete" id="8">Implement Hotwire confirmation success page + resend banner/button and API confirm/resend endpoints until step 7 green.</step>
  <step status="complete" id="9">Write failing Flutter tests: after signup, unconfirmed user sees confirm/resend affordance; social entry points (search/friends/activities) blocked or explained until `email_confirmed`; after confirmed flag from API/me, social unlocks; no password-reset mail changes. Trace [REQ-MOB-001], [REQ-AUTH-004], O2A, O5A.</step>
  <step status="complete" id="10">Implement Flutter auth/session + UI gates until step 9 green (headless/fakes; no Ñata retokenize; no app deep-link confirm — O4A web-only).</step>
  <step status="complete" id="11">Update living docs for start-task truth: SPEC (+ glossary if needed), API_CONTRACT, SYSTEM_ARCHITECTURE, SCHEMA_REFERENCE, BEHAVIOUR_MATRIX planned/automated rows — with [REQ-AUTH-004] tags. Do not mark ROADMAP Done in this plan.</step>
  <step status="complete" id="12">Run full backend RSpec + flutter analyze / flutter test; fix until green. End of start-task implementation scope.</step>
</implementation_plan>

**Lock checklist:** triad recorded; Feature stamped; Domain Model filled; Final check **ACCEPT all**; O1…O7 locked; plan TDD Feature validated (no finish-branch/PR/QA/merge steps). File updated on disk.

## Handoff (Phase 2.1)

**Spec locked 2026-12-06 (America/Costa_Rica).** Owner: ACCEPT all + CONFIRM PLAN.

Plan validation:
- Classification **Feature** + `verification: tdd` → plan has test-first pairs (failing specs then implement) ✓
- Dual auth + SocialAccessGate server-side (SYSTEM_ARCHITECTURE) ✓
- O6A keeps password-reset stub; O4A web-only confirm; O3A backfill ✓
- No finish-branch / Draft PR / remote review / QA / merge steps in `<implementation_plan>` ✓

**Next:** coordinator launches **`start-task`** on a **separate worker** from this session. Explore-task ends here — no further O* cards.


