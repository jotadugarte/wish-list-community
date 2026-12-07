# Explore Session — Web + App AMANEE parity (Ñata)

**Skill:** explore-task  
**Classification:** Feature (visual parity + web CSS repair + **events home product**) — O5A  
**Repo:** jotadugarte/wish-list-community  
**Started:** 2026-12-07 (America/Costa_Rica)  
**Status:** start-task **COMPLETE** — Phase 3 implementation green 2026-12-07 (America/Costa_Rica). Awaiting QA / finish-branch.  
**Durable explore doc:** `/cursor/stores/bc-32a5179f-cc50-4940-94d7-70abc32641c4/docs/explore-web-amanee-parity.md`  
**Owner language:** español cotidiano (“en cristiano”); teléfono vs web primero; **una carta O* a la vez**; A/B/C cortos; recomendación visible.  
**Paridad:** web (Hotwire) **y** Flutter deben verse lo más parecido posible (O1 LOCKED A).  
**Trello:** https://trello.com/b/AREElXrP/estatus-amanee-app — decisiones que necesitan a Ñata → columna **Bloqueado y esperando decisiones**.  
**Out of band:** no implementación; no start-task; no PR desde este explore.

## Opening triad

### What do we know?
- Owner: la web en vivo se ve horrible / nada que ver con el diseño; login sin estilo en `/session/new`; `localhost:3000` a pantalla verde sólida (evidencia PNG).
- Fuente de verdad visual Ñata (PNG owner):
  - Home mock (oscuro + tarjetas pastel + nav inferior Listas/Agregar/Amigos): `/cursor/stores/bc-32a5179f-cc50-4940-94d7-70abc32641c4/media/amanee-design/nata-home-mock.png`
  - Style guide (Fredoka / Plus Jakarta, fondo `#EBF3F6`, pasteles, iconos línea): `…/nata-style-guide.png`
  - Broken refs: `…/web-broken-login.png`, `…/web-broken-green.png`
- Tokens ya en repo: `design/design_tokens.json` v`2026-12-06.2` (AMANEE, primary `#4A5F30`, pastels, nav D, labels ES/EN); Flutter `DesignTokens` / `AppTheme` consumen eso (PR #27 merged).
- Web Hotwire: login usa clases Tailwind (`w-full`, `max-w-md`, …) pero el build `backend/app/assets/builds/tailwind.css` es mínimo (~9KB) y **no parece incluir** esas utilities → login “en crudo” es coherente con CSS incompleto/no regenerado.
- Preferencias: paridad web+app; O* una a una en español; aparcar lo de Ñata en Trello; verification TDD al implementar después.
- Raíz `/` es health de Rails (verde); app miembro vive en `/app`.
- Explore previo de tokens: `/cursor/stores/bc-32a5179f-cc50-4940-94d7-70abc32641c4/docs/explore-nata-visual-tokens.md` + `EXTRACTED_TOKENS.md`.

### What don't we know?
- Material O* de producto: **cerradas O1–O15** (ver Decision log).
- Riesgos de implementación R1–R5 (ver Readiness): abreviaturas exactas, CSS pipeline, pulido desktop, semántica del filtro por día, gaps Flutter en gap-check.
- Pendiente owner: COMPLETE → Final check, o más O*.

### What do we need to define?
- ~~O1–O15~~ locked.
- Owner readiness: COMPLETE → Phase 1.3 Final check, o continuar con O* nueva.
- R1–R5: ACCEPT as risks o convertir en O*/Trello.


## Classification
**Feature** (parity visual + CSS web + home de eventos). Domain Model: en evolución (ver sección).

## Scope fence (in progress)
**In (O1A + O2A + O3A):** Mismo explore web+Flutter; web a fondo; Flutter gap-close; home/eventos oscuro + login/forms claro `#EBF3F6` en ambos. Objetivo “verse lo más parecido posible”.  
**Out (por ahora):** implementar código; finish-branch/PR/QA; cambiar arquitectura fuera de anchors.

## Domain Model
**Firm for plan (O5A + FC ACCEPT all):** ya no es “solo CSS”.
| Entity / VO | Responsibility | Invariants (borrador) |
| :--- | :--- | :--- |
| **EventsHomeFeed** | Próximas listas con `event_date` visibles al usuario | O6A + O14A: propias + visibles; filtro por día de tira; hoy preseleccionado |
| **WeekdayStrip** | 7 días, abrev ES, filtra feed | O13+O14A+O15A: lun→dom; hoy on; tap filtra |
| **EventCard** (UI VO) | Título, fecha, countdown, tint pastel, CTA “ver” | No inventar datos que el usuario no pueda abrir |
| Design tokens / theme | Look AMANEE | O3A light/dark por tipo de pantalla |

Branded types TBD after O6 (p.ej. `EventDate`, `DaysUntil`).

**start-task 3.0 (hands-off, 2026-12-07 America/Costa_Rica):** Domain Model confirmed as-is — EventsHomeFeed, WeekdayStrip, EventCard, Design tokens/theme. No renames/adds.

## Decision log

### O1 — ¿Este explore cubre solo web, o también la app Flutter? — **LOCKED A**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator.

- **A Mismo explore: web Hotwire + Flutter vs Ñata; deben verse lo más parecido posible.** ← **LOCKED**
- ~~B Solo web ahora; Flutter en otro explore.~~
- ~~C Solo Flutter; web aparte.~~

### O2 — ¿Qué tan profundo va Flutter en esta misma entrega? — **LOCKED A**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator.

- **A Web a fondo primero; Flutter solo cerrar huecos reales vs el mock Ñata.** ← **LOCKED**
- ~~B Web y Flutter juntos pantalla a pantalla hasta gemelos.~~
- ~~C Explore mira Flutter pero el plan de implementación solo toca web.~~

### O3 — ¿Fondo claro o oscuro en la “primera pintura”? — **LOCKED A**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator.

- **A Mixto según pantalla:** home/eventos **oscuros** como el mock; login/formularios **claros** `#EBF3F6`; misma regla web + app. ← **LOCKED**
- ~~B Todo arranca claro; oscuro después.~~
- ~~C Todo arranca oscuro como el mock.~~
- ~~D Aparcar en Trello para Ñata.~~

### O4 — ¿Qué pantallas entran en esta primera entrega? — **LOCKED B**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator (en sus palabras: revisar **todas** las pantallas — web entera y app entera vs Ñata).

- ~~A Solo entrada + menú + home de eventos.~~
- **B Todas las pantallas: web completa y app completa vs Ñata.** ← **LOCKED** (owner words; más amplio que “solo área miembro”)
- ~~C Solo que deje de estar rota (CSS), sin perseguir el mock.~~

**Nota con O2A:** el *alcance de revisión/paridad* es todo; en Flutter la *profundidad de implementación* sigue siendo cerrar huecos reales (no rehacer de cero cada pantalla).

### Hallazgo técnico (discovery)
- `GET /` → `rails/health#show` (página verde de “OK”) — encaja con `web-broken-green.png`. Health canónico ya existe en `/up`.
- `Member::HomeController#show` solo hace `redirect_to member_wishlists_path` — **no hay** aún el home de eventos del mock Ñata.
- Shell web actual: nav superior con muchas entradas (listas, compartidas, amigos, reservas, avisos, ajustes), no el bottom nav de 3 del mock.

### O5 — ¿Qué es el “home” frente al mock de eventos de Ñata? — **LOCKED A**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator.

- **A Construir el home real de eventos/dashboard ahora (web + app), no puente ni solo look.** ← **LOCKED**
- ~~B No inventar dashboard; peinar listas; aparcar eventos en Trello.~~
- ~~C Home visual puente con datos existentes, sin producto completo.~~
- ~~D Aparcar en Trello para Ñata.~~

### O6 — ¿De dónde salen las tarjetas del home de eventos? — **LOCKED A**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator.

- **A Tarjetas = listas con `event_date` (tuyas + las que puedes ver), orden por fecha; “ver” abre la lista.** ← **LOCKED**
- ~~B Solo listas de otras personas.~~
- ~~C Nueva entidad Evento/Cumpleaños aparte.~~
- ~~D Aparcar en Trello para Ñata.~~

**Contexto discovery:** `wishlists.event_date` + `REQ-WISH-004`; sin entidad Evento aparte.

### O7 — ¿Menú de 3 botones del mock o el menú amplio de hoy? — **LOCKED A**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator.

- **A Web + app al chrome de 3: Listas / Agregar / Amigos; pantallas secundarias adentro.** ← **LOCKED**
- ~~B Teléfono 3 tabs; web escritorio menú amplio.~~
- ~~C Menú amplio en ambos; mock solo colores.~~
- ~~D Aparcar en Trello para Ñata.~~

### O8 — ¿Dónde vive el home de eventos respecto a los 3 botones? — **LOCKED A**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator.

- **A Home de eventos = aterrizaje post-login; logo AMANEE regresa ahí; los 3 tabs siguen visibles.** ← **LOCKED**
- ~~B Tab Listas es esa pantalla.~~
- ~~C Entrada sigue siendo Listas; home por atajo/logo.~~
- ~~D Aparcar en Trello para Ñata.~~

### O9 — ¿Qué debe mostrar la raíz `/` (hoy verde)? — **LOCKED A**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator.

- **A Raíz `/` → app: sin sesión login; con sesión home de eventos (O8A). Health solo en `/up`.** ← **LOCKED**
- ~~B Portada pública de marca.~~
- ~~C Dejar `/` como health verde.~~

### O10 — ¿Qué hace el botón central “Agregar”? — **LOCKED A**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator.

- **A “Agregar” (+) abre menú corto: Nueva lista / Nuevo regalo.** ← **LOCKED**
- ~~B Directo a crear lista.~~
- ~~C Directo a agregar regalo.~~
- ~~D Aparcar en Trello para Ñata.~~

### O11 — ¿Dónde viven avisos, ajustes, reservas, compartidas? — **LOCKED A**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator.

- **A Secundarias desde el avatar / “Mi cuenta” (avisos, reservas, compartidas, ajustes, etc.).** ← **LOCKED**
- ~~B Repartir por tema entre Listas/Amigos/avatar.~~
- ~~C Aparcar mapa exacto en Trello para Ñata.~~

### O12 — Si el home no tiene fechas, ¿qué ves? — **LOCKED A**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator.

- **A Mensaje claro + botón para crear** (empty state educable; home sigue siendo aterrizaje). ← **LOCKED**
- ~~B Saltar a Listas si no hay fechas.~~
- ~~C Tarjetas demo de mentira.~~

### O13 — ¿Qué son las bolitas 1–5 del mock? — **LOCKED (owner product)**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator (no A/B/C; corrección de producto).

- **Son los días de la semana.** El mock mostró 5; deben ser **7**.
- Etiquetas: **abreviaturas cortas en español** de los nombres de los días (diminutivos/abrevs).
- ~~A No funcionales / aparcar.~~ ~~B Filtros sin definir.~~ ~~C Tutorial.~~ ~~D Solo Trello.~~

### O14 — ¿Al tocar un día de la tira, qué pasa? — **LOCKED A**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator.

- **A La tira filtra el home a ese día; “hoy” viene preseleccionado.** ← **LOCKED**
- ~~B Solo marca; no filtra.~~
- ~~C Abre detalle/calendario de ese día.~~

### O15 — ¿La semana de la tira empieza en lunes o domingo? — **LOCKED A**
**Locked 2026-12-07 (America/Costa_Rica)** — owner vía coordinator.

- **A Semana empieza en lunes** (lun → dom). ← **LOCKED**
- ~~B Empieza en domingo.~~
- ~~C Según locale del dispositivo.~~

## Readiness (Step 1.2)
Locks productivos: **O1A O2A O3A O4B O5A O6A O7A O8A O9A O10A O11A O12A O13(product) O14A O15A**.

**R1–R5 ACCEPT RISK** — owner **C** 2026-12-07 (America/Costa_Rica) vía coordinator.

### Cerrado en discovery
- Alcance web+app; web deep / Flutter gaps; tema mixto; todas las pantallas; home eventos real; feed por `event_date`; chrome 3 tabs; aterrizaje; `/`→app; Agregar menú; avatar secundarias; empty A; tira 7 días ES filtra con hoy; lunes primero.

### Queda como riesgo / default de implementación (no bloquea si owner ACCEPT)
- **R1 Abreviaturas exactas:** default propuesto `lun mar mié jue vie sáb dom` (i18n); Ñata puede retocar tipografía después.
- **R2 CSS web roto:** regenerar Tailwind / tokens en Hotwire — detalle de plan TDD, no O*.
- **R3 Actividades / otras rutas:** viven bajo avatar (O11A) salvo que el owner abra O* nueva.
- **R4 Desktop:** misma IA (3 tabs + avatar); layout adaptativo sin menú largo — riesgo de pulido visual.
- **R5 Filtro “ese día”:** interpretación = eventos cuya `event_date` cae en esa fecha de calendario (próxima ocurrencia de ese weekday en la semana mostrada / día seleccionado concreto) — afinar en plan; ACCEPT risk si owner OK.

### Pregunta al owner
¿El spec se siente completo para pasar a **Final check** (Phase 1.3), o falta otra carta O*?

## Dark corners & pitfalls

**Final check (Phase 1.3) — ACCEPT all LOCKED** (owner vía coordinator, 2026-12-07 America/Costa_Rica)

### Readiness risks
- **R1–R5 ACCEPT RISK** (owner C, same day)

### FC locks
- **FC1 ACCEPT:** Tira = semana calendario actual (lun→dom); tap filtra `event_date` = esa fecha concreta.
- **FC2 ACCEPT:** `event_date` sigue opcional; empty CTA empuja listas con fecha.
- **FC3 ACCEPT:** Nuevo regalo → elegir lista → form; sin listas → crear lista.
- **FC4 ACCEPT:** Público/legal/secret-link/signup = tokens AMANEE sin chrome 3 tabs; chrome solo miembro autenticado; admin guide funcional.
- **FC5 ACCEPT:** Orden CSS → shell+home eventos → resto + Flutter gaps.
- **FC6 ACCEPT RISK:** Banner/gates email-confirm solo skin.
- **FC7 ACCEPT RISK:** EN `Mon Tue…`; semana sigue lunes-first.

## Aparcamiento (Trello / Ñata)
- _(ninguno abierto por O13 — owner lock directo)_
- Pendiente posible: redacción exacta de las 7 abreviaturas si Ñata tiene preferencia tipográfica.

## Lock checklist (Phase 1.4) — PASS
- Opening triad recorded ✓
- Classification: **Feature** ✓
- Domain Model populated (EventsHomeFeed / WeekdayStrip / EventCard / theme) ✓
- Final check done; FC1–FC7 **ACCEPT all** ✓
- Dark corners recorded ✓
- Every O* answered or risk-accepted (O1–O15 + R1–R5 + FC1–FC7) ✓
- `docs/core/BEHAVIOUR_MATRIX.md` exists — no behaviour-matrix offer ✓
- Plan is Feature test-first; scanned: **no** finish-branch / Draft PR / remote review / QA / merge ✓
- Conforms to SYSTEM_ARCHITECTURE: Hotwire+Tailwind+Stimulus; Flutter thin `/api/v1`; SharedDesignTokens; server authority; no SPA ✓

## Implementation plan
**File updated on disk for CONFIRM PLAN.** verification=`tdd`.

<implementation_plan>
  <step id="1" status="complete">Write failing request/system specs that prove the Tailwind/CSS pipeline serves session+member utilities: `GET /session/new` is not an unstyled raw form (stylesheet present; key layout utilities available). Trace [REQ-ARCH-001], FC5.</step>
  <step id="2" status="complete">Fix web asset pipeline until step 1 green: `tailwindcss-rails` content paths cover views; rebuild `app/assets/builds/tailwind.css`; inject AMANEE CSS variables from `SharedDesignTokens` into layouts (light forms / dark home per O3A). No React/Vue/Vite. Trace [REQ-ARCH-001], R2, O3A.</step>
  <step id="3" status="complete">Write failing routing/request specs for O9A: `GET /` logged-out → login; logged-in → member events home; `GET /up` remains health OK. Trace [REQ-ARCH-001], O9A, O8A.</step>
  <step id="4" status="complete">Implement root route change (health only on `/up`) until step 3 green.</step>
  <step id="5" status="complete">Write failing specs for events-home feed query/service: own + visible wishlists with non-nil `event_date`; privacy/friendship/block rules unchanged; order by date; filter by concrete calendar date (FC1); empty when none. No new Event AR model. Trace [REQ-WISH-002], [REQ-WISH-004], O6A, O14A, FC1.</step>
  <step id="6" status="complete">Implement feed query/service until step 5 green (server authority).</step>
  <step id="7" status="complete">Write failing Hotwire request/system specs for shell+home: `/app` landing = events home; AMANEE logo → home; 3 tabs Listas/Agregar/Amigos; Agregar menu Nueva lista/Nuevo regalo; avatar/Mi cuenta → notifications, reservations, shared, settings, activities; 7-day Mon-first strip (ES defaults lun…dom); day filter + today selected; empty message + create CTA. Trace [REQ-ARCH-001], O5A–O15A, O12A, FC5.</step>
  <step id="8" status="complete">Implement Hotwire member layout + `Member::HomeController` dashboard + Stimulus as needed until step 7 green; keep Pundit patterns; secondary screens stay existing routes. Trace O7A, O8A, O11A, FC4.</step>
  <step id="9" status="complete">Write failing Hotwire specs for Agregar FC3: Nueva lista → wishlist new (`event_date` optional FC2); Nuevo regalo → picker → item form; zero wishlists → create wishlist. Trace [REQ-WISH-001], O10A, FC2, FC3.</step>
  <step id="10" status="complete">Implement Agregar menu + picker until step 9 green.</step>
  <step id="11" status="complete">Write failing smoke/request specs: remaining member surfaces render under new shell without auth regressions; public session/signup/legal/secret-link use light AMANEE tokens without 3-tab chrome; unconfirmed banner still shows (FC6 skin only). Trace [REQ-AUTH-004], [REQ-SOC-001], [REQ-ACT-001], [REQ-COGIFT-001], O4B, FC4, FC6.</step>
  <step id="12" status="complete">Restyle remaining Hotwire member + public auth/legal/secret-link templates to AMANEE tokens until step 11 green (no business-rule changes).</step>
  <step id="13" status="complete">Write failing API specs if Flutter needs a dedicated events-home endpoint mirroring step 5 visibility; otherwise N/A with justification and client tests that still use server wishlist privacy. Prefer shared server feed for parity. Trace [REQ-ARCH-001], O6A, O2A.</step>
  <step id="14" status="complete">Implement API feed (or confirm N/A) until step 13 green.</step>
  <step id="15" status="complete">Write failing Flutter tests: post-login events home; Mon-first 7-day strip; today + filter; empty CTA; 3-tab shell; Agregar sheet; avatar secondaries; light login vs dark home tokens; gap-close only (O2A). Trace [REQ-MOB-001], [REQ-ARCH-001], O2A, O3A, O5A–O15A.</step>
  <step id="16" status="complete">Implement Flutter shell + events home + Agregar/avatar until step 15 green.</step>
  <step id="17" status="complete">Write failing Flutter tests for remaining feature surfaces under AMANEE tokens/shell — gap-close only where divergent. Trace O4B, O2A.</step>
  <step id="18" status="complete">Apply Flutter gap-close until step 17 green.</step>
  <step id="19" status="complete">Update living docs: SPEC (+ glossary if feed named), API_CONTRACT if new endpoint, SYSTEM_ARCHITECTURE member IA, BEHAVIOUR_MATRIX rows; SCHEMA_REFERENCE only if schema changes (expect none). Do not mark ROADMAP Done here.</step>
  <step id="20" status="complete">Run full backend RSpec + `flutter analyze` / `flutter test`; fix until green. End of start-task implementation scope.</step>
</implementation_plan>

## Phase 2.1 validation — PASS
- Classification Feature + TDD: starts with failing tests; paired implement steps ✓
- No finish-branch / PR / remote review / QA / merge in plan ✓
- SYSTEM_ARCHITECTURE: Hotwire+Tailwind+Stimulus; Flutter `/api/v1`; SharedDesignTokens; server authority; no SPA ✓
- **CONFIRM PLAN** — owner A, 2026-12-07 (America/Costa_Rica)

**Next:** owner launches **`start-task`** (separate run). This explore does not start implementation.




## QA reviewer record — 2026-12-07 (Web + App AMANEE parity)

**Delivery:** not posted  
**Branch:** `cursor/web-amanee-parity-8e5a`  
**PR:** https://github.com/jotadugarte/wish-list-community/pull/29  
**Profile:** `docs/ai/qa_profile.md`  
**Matrix:** `/cursor/stores/bc-32a5179f-cc50-4940-94d7-70abc32641c4/internal/web-amanee-parity-qa-matrix.md`  
**Environment:** Ruby 3.4.13 + Postgres 16 + Flutter 3.50.2 / Dart 3.14.2 (ad-hoc install on bare cloud snapshot; no computerUse)

### What was tested (cloud)
| ID | Result | Evidence |
| :--- | :--- | :--- |
| QA-AM-01 | passed | `flutter test test_qa/smoke_amanee_parity_test.dart` LoginScreen light tokens |
| QA-AM-02 | passed | same file — es/en events-home strings + Mon-first strip |
| QA-AM-03 | passed | `amanee_css_pipeline_spec.rb` 2/0 |
| QA-AM-04 | passed | `root_routing_spec.rb` 3/0 |
| QA-AM-05 | passed | `events_home_feed_query_spec.rb` 4/0 |
| QA-AM-06 | passed | `member_events_home_shell_spec.rb` 3/0 |
| QA-AM-07 | passed | `member_agregar_flow_spec.rb` 3/0 |
| QA-AM-08 | passed | `amanee_surface_smoke_spec.rb` 3/0 |
| QA-AM-09 | passed | `api/v1/events_home_spec.rb` 2/0 |
| QA-AM-10 | passed | `events_home_test.dart` 2/0 |
| QA-AM-11 | passed | `app_screens_test.dart` 9/0 |
| QA-AM-12 | passed | `flutter analyze` clean; `flutter test` **132 passed, 1 skipped** |
| QA-AM-13 | passed | full RSpec **696 examples, 0 failures** |
| QA-AM-14 | owner to run | real-browser visual vs Ñata mock |
| QA-AM-15 | owner to run | Flutter simulator/device events home |
| QA-AM-16 | out of scope | live SMTP/FCM/computerUse |

### Notes
- Initial Flutter smoke compile error was a **test-scaffolding mistake** in the temporary QA file (`DesignTokens.colors`); corrected in temp file only — no product code changed. Re-run passed.
- Temp QA files removed after pass: `mobile/test_qa/smoke_amanee_parity_test.dart`.
- **Product bugs found in cloud rows:** none.
- Cloud environment lacked Ruby/Flutter/Postgres at start; installed ad-hoc for this pass. Prefer baking them into the Cursor Environment (dashboard) for future agents.

