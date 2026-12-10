# Task: gift-alerts-profile-ux

## Classification
Bugfix (UX/i18n/reliability) — gift form, notification prefs, profile photo; web parity.

## Opening triad
### What we know
- Owner (Android, Spanish): gift priorities show in English.
- Amazon URL: "Vista previa" did nothing; "Usar vista previa" set title to "Amazon" without article title/price.
- Currency is free text; should be a selector.
- Save without price: error poorly visible; with price: missing translation error.
- Naming mismatch: entry says "Nuevo Regalo"; inside "Agregar item" / "Guardar item".
- Owner asked if "avisos" = notifications.
- Notification prefs in Spanish still show lots of English; options feel too many — simplify.
- Profile photo upload: "algo salió mal, intentar de nuevo".
- Product preference: same capability on web + Flutter; verify web for each issue.
- Existing link-preview / price-against-link work may already exist in codebase (prior sprint).

### What we don't know
- (resolved in decision log)

### What we need to define
- (resolved in decision log)

## Decision log
### Locked
- **O1 Alcance:** un solo paquete (A) — regalo + avisos + foto + chequear web. Locked 2026-12-09.
- **O2 Vista previa:** esencial + tienda (B) — título real, precio, moneda, imagen; tienda aparte (no como título). Locked 2026-12-09.
- **O3 Monedas:** lista regional corta (B) — CRC, USD, EUR, MXN. Locked 2026-12-09.
- **O4 Avisos:** tres interruptores (A) — teléfono, correo, recordatorios; defaults sensatos. Locked 2026-12-09.
- **O5 Naming:** avisos = notificaciones (confirmado en chat). Locked 2026-12-09.
- **O7 Textos:** todo “regalo” / gift (A). Locked 2026-12-09.
- **O6 Paridad web:** app + web juntos (A). Locked 2026-12-09.
- **O8 Day circles:** decorative only — **7** Mon–Sun dots mark **today**; do **not** filter dashboard (Flutter + Hotwire). Owner confirmed C / "Son 7 bolitas, no 5." Locked 2026-12-09.

### Open
- (none)

### Deferred
- (none)

## Domain Model
none — Bugfix/UX; revisit if prefs schema changes.

## Scratchpad
Restored from explore (coordinator transcript) for start-task hands-off. Source: internal recovery of locked plan 2026-12-09.

## Classification stamp
Bugfix (UX/i18n/reliability) — gift form, notification prefs, profile photo; web parity.

## Dark corners & pitfalls
- Amazon/other retailers may block scrapers: preview can fail even when UX is correct; need clear Spanish error + keep manual fields.
- "Vista previa" vs "Usar vista previa" flow may be two-step; both must work or collapse to one clear action.
- Currency selector must not break existing items with free-text currencies outside CRC/USD/EUR/MXN.
- Notification prefs simplification: map old many toggles → 3 masters without wiping user choices silently.
- Profile photo failure: distinguish permission vs API vs size; show readable olive/primary errors (AA).
- Missing translation keys must be found end-to-end (Flutter + Rails i18n).
- Priorities English: likely enum labels not wired to AppStrings/locale.

## Final check status
- Opening triad: complete
- Decisions O1–O7 locked
- Open: none
- Owner confirmed plan 2026-12-09

<implementation_plan>
  <step id="1" status="complete">Write failing Flutter and Rails tests for: Spanish priority labels; link preview applying title/price/currency/image + separate store; currency as selector (CRC/USD/EUR/MXN); gift copy (Nuevo/Agregar/Guardar regalo); visible Spanish save errors (no missing translation); simplified 3-toggle notification prefs i18n; profile photo upload failure messaging.</step>
  <step id="2" status="complete">Fix gift-form i18n (priorities, buttons, titles, error strings) on Flutter and Hotwire so Spanish surfaces never show English enums or missing-translation keys; ensure errors use readable primary ink.</step>
  <step id="3" status="complete">Implement/repair link-preview flow (Vista previa + Usar vista previa or unified action): fill real title, price, currency, image; put store name in a separate field; clear Spanish failure when scrape is blocked; keep manual edit.</step>
  <step id="4" status="complete">Replace free-text currency with selector CRC/USD/EUR/MXN on app+web; migrate/display safely for any existing out-of-list currencies.</step>
  <step id="5" status="complete">Simplify notification preferences UI to three masters (phone, email, event/list reminders) with sensible defaults; Spanish labels; map prior granular prefs without silent wipe; parity on web.</step>
  <step id="6" status="complete">Fix profile photo upload path and user-visible Spanish errors (permission/network/size) on Flutter and matching web upload if present.</step>
  <step id="7" status="complete">Run focused Flutter + RSpec suites for these surfaces; adjust until green.</step>
  <step id="8" status="complete">Record verification notes in the session for start-task handoff (no finish-branch/PR/QA/merge steps).</step>
</implementation_plan>

## Plan confirmation
- Owner confirmed plan 2026-12-09.
- Spec locked; start-task hands-off in progress.

## Verification notes (Phase 3)
- Branch: `cursor/gift-alerts-profile-ux-fd83`
- Focused Flutter (2026-12-09): gift_alerts_profile_ux_test, item_form_screen_test, link_preview_price_test, activity_b_screens_test (prefs), app_strings_test → **22 passed**
- Focused RSpec: gift_alerts_profile_ux_spec, member_notifications_settings_spec, link_previews (api+member), open_graph_preview_spec, profile_photo specs, api items_spec, item_spec → **52 passed, 0 failures**
- Surfaces shipped: Spanish priorities; store_name + blocked preview copy; CRC/USD/EUR/MXN selector (legacy GBP safe); regalo/gift copy; Spanish save errors + primary ink; 3 avisos masters; profile photo permission/network Spanish errors; Avisos naming kept on prefs/nav.
- Out of scope here: finish-branch / PR / QA / merge (per owner handoff).

## QA reviewer record
- Date: 2026-12-09 (America/Costa_Rica)
- Marker: posted
- Environment: cloud headless (RSpec + Flutter widget/unit; no simulator/browser agent)
- Scope: gift alerts / profile UX + decorative home day circles (WLC-62 / task_gift-alerts-profile-ux)

### Prerequisites
- Backend test DB / factories: ready
- Flutter mocks (`ApiClient`): ready
- Owner-only (simulator/device/real browser): not run

### Matrix (executed)
| ID | Surface | Type | Result | Evidence |
| :--- | :--- | :--- | :--- | :--- |
| QA-1 | Gift form Spanish priorities/currency/errors | functional | passed | `flutter test` gift_alerts_profile_ux_test + item_form |
| QA-2 | Link preview title/price/store separate | functional | passed | gift_alerts + link_preview_price_test |
| QA-3 | Avisos three masters prefs | functional | passed | gift_alerts prefs + member_notifications_settings + api notifications |
| QA-4 | Profile photo Spanish errors | functional | passed | gift_alerts profile photo group |
| QA-5 | Hotwire gift/avisos/currency parity | functional | passed | gift_alerts_profile_ux_spec (RSpec) |
| QA-6 | Home 7 day circles decorative, no filter | functional | passed | events_home_* Flutter + RSpec shell/query/api |
| QA-7 | Full suite regression | regression | passed | `bundle exec rspec` 770/0; `flutter test` 179; `bin/rubocop` clean |

### Not run (owner)
- Real-device Flutter home strip / gift form UX
- Real-browser Hotwire home strip taps
- Live storefront scrape / SMTP / FCM

### Product bugs
- none found in executed rows
