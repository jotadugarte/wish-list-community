# Explore Session — Backlog v1 Activities: "don't repeat last year's gift" (optional)

**Skill:** explore-task  
**Classification:** Feature  
**Repo:** jotadugarte/wish-list-community  
**Base:** `origin/main` @ `d753cd7` (Merge PR #22 — Group Co-Gifting)  
**Started:** 2026-11-28 (America/Costa_Rica)  
**Status:** start-task **Phase 3 COMPLETE** (hands-off). All 12 plan steps green. Branch `cursor/v1-dont-repeat-last-year-gift-759d`. Awaiting QA / finish-branch from owner. No finish-branch started.  
**Durable explore doc:** `/cursor/stores/bc-32a5179f-cc50-4940-94d7-70abc32641c4/docs/explore-v1-dont-repeat-last-year-gift.md`  
**Owner language:** español cotidiano (“en cristiano”); teléfono vs web primero; una carta O* a la vez; A/B/C cortos.  
**Out of band:** Ñata visual / DesignTokens — no bloquean. Confirmación de email es otro ítem de backlog (no absorber salvo O1).

## Opening triad

### What do we know?
- ROADMAP Backlog on `origin/main`: **Backlog v1 — Activities: "don't repeat last year's gift" (optional)** — una sola línea; sin bullets de detalle ni REQ-ID aún.
- Actividades A+B ya viven: amigo secreto / regalos abiertos, listas de actividad, reservas, Path 1/2 de regalos, `GiftRecord` (`purchased_secret` → `delivered_pending_confirmation` → `received_confirmed`).
- Co-gifting de grupo en listas personales ya cerró (PR #22). Confirmación de email y “validar precio vs link” siguen en backlog aparte.
- Hoy **no** hay pantalla ni aviso de “qué le regalaste el año pasado” / historial entre personas.
- Stack: Rails autoridad; Hotwire + Flutter clientes finos; **misma capacidad** en web y teléfono (preferencia del proyecto).
- Verification: `tdd`. Behaviour matrix ya existe (no re-ofrecer).
- **O1A LOCKED** (owner 2026-11-28, America/Costa_Rica): soft private tip in **activities only**; no personal-list history; no email/price absorb.
- **O2A LOCKED** (owner 2026-11-28, America/Costa_Rica): tip appears when opening assignee / their activity list (before choose/reserve).
- **O3 HYBRID LOCKED** (owner free-form 2026-11-28, America/Costa_Rica): tip content is a **historial de regalos recibidos** (plural), **not** only “the last gift I gave in activities”. Surface still activities-only (O1A + O2A).
- **O3′A LOCKED** (owner 2026-11-28, America/Costa_Rica): tip shows **all gifts Ana already received** (from anyone), so Carlos can avoid repeating something she already got.
- **O4A LOCKED** (owner 2026-11-28, America/Costa_Rica): tip shows **item titles only**; **never** who gifted.
- **O5A LOCKED** (owner 2026-11-28, America/Costa_Rica): titles come only from gifts Ana **received in activities** (any past activity); not personal lists; not current-activity-only.
- **O6 HYBRID LOCKED** (owner free-form 2026-11-28, America/Costa_Rica): Ana **can turn off** the tip **when joining** the activity (opt-out at join). Default = tip on; not pure O6A (no switch) and not O6C (opt-in default off).
- **O7A LOCKED** (owner 2026-11-28, America/Costa_Rica): opt-out **only at join**; no post-join flip in this delivery.
- **FC1A + FC2A LOCKED**; **FC3 + FC4 ACCEPT RISK**; **ACCEPT parks LOCKED** (owner 2026-11-28, America/Costa_Rica).

### What don't we know?
- ~~Material product decisions~~ — closed. Awaiting **CONFIRM PLAN**.

### What do we need to define?
- Owner **CONFIRM PLAN** → coordinator launches `start-task` on a **new worker**.

## Classification
**Feature**

## Scope fence
**In (O1A + O2A + O3 HYBRID):** soft private tip **inside activities only**, when opening assignee / their activity list; tip content = **historial de regalos recibidos** (not merely last gift I gave). Web + Flutter parity. No absorb of email confirmation or price-vs-link.

**Out:** dedicated personal-list gift-history product surface (O1B); parking whole feature (O1C); email confirmation; price-from-link; DesignTokens / Ñata; post-join opt-out edit (O7B). Tip = Ana’s **activity-received** gift **titles** only, never gifter (**O3′A + O4A + O5A**). Ana **opt-out only at join** (**O6 HYBRID + O7A**).

## Domain Model
_(Feature — firm for plan; O1…O7 + FC1A + FC2A + ACCEPT RISK FC3/FC4 + ACCEPT parks)_

| Entity / VO | Responsibility | Invariants |
| :--- | :--- | :--- |
| **ActivityReceivedGiftTip** (read model / payload) | Soft tip titles for the person Carlos opens in an activity | Titles only; never gifter identity; empty → omit tip |
| **ReceivedGiftTitle** (VO) | Single display title string | From activity-scoped `received_confirmed` gifts only (O5A); Path 2 included |
| **ParticipantReceivedTipOptOut** | Per-activity flag set at join/create | Default tip **on** (opt-out false); settable **only** at join/create (O6/O7A); FC1 existing rows default on; FC2 creator gets same control at create |
| **ActivityReceivedTipQuery** (service) | Load titles for target participant | Respects target’s opt-out; viewer must pass existing activity visibility gate; cap ~10 (FC3 risk); soft-delete title retention preferred (FC4 risk) |

## Decision log

### O1 — ¿Qué entra en esta primera entrega? — **LOCKED A** (owner 2026-11-28, America/Costa_Rica)
Solo actividades: aviso suave y privado (“el año pasado le regalaste X”) para quien regala. Misma cosa en web y app. Sin historial general fuera de actividades. Sin meter confirmación de email ni otras cosas del backlog.

### O2 — ¿En qué momento aparece el aviso? — **LOCKED A** (owner 2026-11-28, America/Costa_Rica)
Tip al abrir a tu persona / su lista dentro de la actividad (antes de elegir). Misma regla en amigo secreto y regalos abiertos; paridad web + app.

### O3 — ¿Qué cuenta como “el regalo del año pasado”? — **LOCKED HYBRID** (owner free-form 2026-11-28, America/Costa_Rica)
Owner rejected pure A/B/C. Tip must cover a **historial de regalos recibidos** (all relevant **received** gifts), **not** only “the last gift I gave in activities.” Rejects O3A (single last gift I gave), O3B (similar-activity gate), and gifts-I-gave-only reading of O3C. Surface timing/scope still O1A + O2A (activities; on open person/list).

### O3′ — ¿De quién son esos “regalos recibidos”? — **LOCKED A** (owner 2026-11-28, America/Costa_Rica)
Tip shows **all gifts Ana already received** (from anyone). Carlos sees that she already got those items so he doesn’t gift a duplicate. Not limited to Carlos→Ana gifts.

### O4 — ¿Qué detalle ve Carlos (y qué queda oculto)? — **LOCKED A** (owner 2026-11-28, America/Costa_Rica)
Tip shows **item titles only** of what Ana already received. **Never** who gifted. No activity/list provenance line in the tip (that was O4B).

### O5 — ¿De dónde salen esos títulos de “Ana ya recibió”? — **LOCKED A** (owner 2026-11-28, America/Costa_Rica)
Titles from gifts Ana **received in activities only** (any past activity). Not personal lists. Not current-activity-only.

### O6 — ¿Ana puede apagar ese tip sobre lo que ella ya recibió? — **LOCKED HYBRID** (owner free-form 2026-11-28, America/Costa_Rica)
Ana **can turn off** the tip **when joining** the activity (opt-out at join). Default remains tip **on** unless she opts out at join. Rejects pure O6A (no switch) and O6C (opt-in default off). Not a global settings page — choice happens in the **join/accept** flow for that activity.

### O7 — ¿Ese “apagar” es solo al unirse, o también después? — **LOCKED A** (owner 2026-11-28, America/Costa_Rica)
Opt-out **only at join**. No post-join flip in this delivery.

## Dark corners & pitfalls

1. **Participantes que ya estaban** en una actividad cuando llega la feature: no pasaron por el join nuevo con el checkbox → ¿tip ON por defecto (FC1A) o un prompt único (FC1B)?
2. **Creador** de la actividad: a veces no “acepta invitación”; ¿mismo opt-out en create, o tip ON fijo para el creador?
3. **Lista larga:** muchas actividades pasadas → muchos títulos; sin tope definido (riesgo de UI densa).
4. **Sin historial:** Ana nunca ha recibido en actividades → tip ausente (no inventar texto ruidoso) — riesgo de implementación salvo que el owner quiera copy vacío.
5. **Ítems borrados / regalos anulados:** ¿el título sigue en el tip si el ítem se soft-deleteó después de `received_confirmed`?
6. **Path 2 / sin gifter claro:** O3′A incluye “de cualquiera”; títulos de recibidos Path 2 siguen contando (coherente) — confirmar como riesgo OK.
7. **Amigo secreto:** tip solo cuando Carlos puede abrir la lista de Ana (visibility gate); no filtrar identity del regalador pasado (O4A).
8. **Privacidad percibida:** Ana opt-out solo al join; si se arrepiente mid-activity no puede apagar (O7A) — documentado.
9. **REQ-ID** nuevo (p. ej. `REQ-ACT-00x`) y nombre de preferencia en join — naming en plan / docs, no bloquea producto.
10. **Ñata / DesignTokens:** tip usa tokens actuales; retokenize fuera.

### Final check — **CLOSED** (owner 2026-11-28, America/Costa_Rica)

**FC1A LOCKED:** already-accepted participants → tip **ON** by default (no prompt).  
**FC2A LOCKED:** creator gets the **same opt-out control at create**.  
**FC3 ACCEPT RISK:** title cap ~10 (+ ellipsis if needed) left to implementation.  
**FC4 ACCEPT RISK:** prefer keep title after soft-delete if `received_confirmed` happened; impl detail.  
**ACCEPT parks LOCKED:** email confirmation; price-vs-link; personal-list history surface; post-join opt-out edit; gifter identity in tip; DesignTokens/Ñata retokenize.

## Lock checklist (1.4) — PASS
- [x] Opening triad recorded  
- [x] Classification **Feature**  
- [x] Domain Model populated  
- [x] Final check done; dark corners recorded  
- [x] Every open answered, deferred, or implementation risk  
- [x] Behaviour matrix already exists (no re-offer)  
- [x] Plan has no finish-branch / PR / QA / merge steps; TDD for Feature  

## Implementation plan

<implementation_plan>
  <step status="complete" id="1">Write failing model/migration specs for per-activity participant flag `hide_received_gift_tip` (boolean, default false = tip ON): settable on activity create (creator/FC2A) and on invite accept/join (O6 HYBRID); immutable after join (O7A); existing accepted rows default false (FC1A). Trace [REQ-ACT-006], O6, O7A, FC1A, FC2A.</step>
  <step status="complete" id="2">Implement schema + ActivityParticipant (or equivalent) attribute and create/accept wiring until step 1 green — models/services only.</step>
  <step status="complete" id="3">Write failing service specs for ActivityReceivedTipQuery: given Ana has activity-scoped `received_confirmed` gifts (any past activity, any gifter including Path 2), when Carlos may view Ana under existing ActivityVisibilityGate and Ana has not opted out, return ordered title-only list (never gifter_id/username); omit tip when empty or Ana opted out; exclude personal-list received gifts (O5A); apply soft cap ~10 (FC3 risk); prefer retaining titles when item soft-deleted after received (FC4 risk). Trace [REQ-ACT-006], O3 HYBRID, O3′A, O4A, O5A.</step>
  <step status="complete" id="4">Implement ActivityReceivedTipQuery (and any VO) until step 3 green.</step>
  <step status="complete" id="5">Write failing /api/v1 request specs: activity person/list (or assignee) payloads include `received_gift_tip: { titles: [...] }` only for authorized viewers when tip applies; absent when opted out / empty / unauthorized; create + accept endpoints accept opt-out param and reject later PATCH of the flag (O7A). Trace [REQ-ACT-006], [REQ-ARCH-001], O2A.</step>
  <step status="complete" id="6">Implement API serializers/controllers until step 5 green.</step>
  <step status="complete" id="7">Write failing Hotwire request/system specs: tip titles visible when opening assignee/list on activity board; create + accept flows expose join-time opt-out; never show gifter identity; DesignTokens defaults. Trace [REQ-ACT-006], O1A, O2A, O4A, FC2A.</step>
  <step status="complete" id="8">Implement Hotwire surfaces until step 7 green.</step>
  <step status="complete" id="9">Write failing Flutter tests: same tip on open person/list; create/accept opt-out; titles only; parity with API. Trace [REQ-MOB-001], [REQ-ACT-006].</step>
  <step status="complete" id="10">Implement Flutter until step 9 green (headless/fakes; no Ñata retokenize).</step>
  <step status="complete" id="11">Update living docs for start-task truth: SPEC (+ glossary if needed), API_CONTRACT, SYSTEM_ARCHITECTURE, SCHEMA_REFERENCE, BEHAVIOUR_MATRIX planned/automated rows — with [REQ-ACT-006] tags. Do not mark ROADMAP Done in this plan.</step>
  <step status="complete" id="12">Run full backend RSpec + flutter analyze / flutter test; fix until green. End of start-task implementation scope.</step>
</implementation_plan>

## QA reviewer record — 2026-11-28 (America/Costa_Rica)

**Delivery:** not posted  
**Branch:** `cursor/v1-dont-repeat-last-year-gift-759d` / PR #24  
**Scope:** REQ-ACT-006 don't-repeat last-year gift tip  
**Environment:** Cloud headless — Rails RSpec + Flutter `flutter test` / `flutter analyze`. No browser/simulator.

### Prerequisites
- Postgres test DB: ready
- Ruby/Flutter toolchains: ready
- Seed/factories: ready (no staging API)

### Matrix results
| ID | Tenant | Role | Surface | Type | Result |
| :--- | :--- | :--- | :--- | :--- | :--- |
| QA-S01 | default | member peer | API tip query + request specs | smoke | passed |
| QA-S02 | default | member | Hotwire tip request specs | smoke | passed |
| QA-S03 | default | member | Flutter tip unit tests | smoke | passed |
| QA-F01 | default | Carlos peer | API wishlist show tip titles only | functional | passed |
| QA-F02 | default | Ana invitee | Accept opt-out persists; tip omitted | persistence | passed |
| QA-F03 | default | Flutter client | Parse tip titles / empty omit | functional | passed |
| QA-L01 | default | Hotwire | es+en tip i18n keys | locale | passed |
| QA-L02 | default | Flutter | es+en AppStrings tip labels | locale | passed |
| QA-O01 | default | member | Real device board walk | functional | owner to run (deferred per prefs) |

### Not run
- Simulator / real-device Flutter board UX (owner-deferred)
- Live browser Hotwire walk (no computerUse; headless request specs covered)

### Verdict
No product bugs found in cloud-runnable rows. Temporary QA files removed after pass.

## Review disposition

### Code review pass 1 — FIX all (owner 2026-11-28 America/Costa_Rica)
1. Flutter create opt-out UI — **fixed**
2. API tip for owner — **fixed** (query omits when viewer == owner)
3. Long title crash — **fixed** (truncate to MAX_LENGTH)
