# Task: amanee-design-tokens-fix

## Classification
Bugfix (visual) — AMANEE color placement does not match Ñata PNG guide + mockup.

## Opening triad
### What we know
- PNG 1 (`/cursor/stores/self/media/amanee-style-guide.png`): tokens — Fondo `#EBF3F6`; pastels cream `#FFF4DF`, rose `#EED2CE`, lavender `#DCD4F8`, mint `#DCF0C3`; brand olive for logo/titles/icons; Fredoka + Plus Jakarta Sans; icon stroke style must match.
- PNG 2 (`/cursor/stores/self/media/amanee-mockup-home.png`): placement — pastel event cards; olive text/icons; bottom nav bar is **white** (not dark); numbered day circles white / selected olive.
- Owner lock (2026-12-08): **solo para el fondo → B** = app fondo `#EBF3F6` (guía), no el negro del mockup.
- Shared file already has light palette with those hexes (`design/design_tokens.json`); dark palette still has `bg #000000` / dark `surface`.
- Architecture: `design/design_tokens.json` → Rails `SharedDesignTokens` + Flutter `SharedDesignTokenCatalog`; Events home historically forced dark tokens; shell bottom bar uses `tokens.surface`.
- Product preference: same options on web + Flutter.

### What we don't know
- Whether AMANEE still ships a system dark mode, or light-only for brand surfaces.
- Exact scope of screens to fix this pass (home+shell only vs every auth/settings surface).
- Whether web Hotwire home/shell must match in the same PR.
- Day-strip / featured-card mapping when fondo is light (circles stay white-on-`#EBF3F6`?).

### What we need to define
- Light-only vs keep dark palette.
- Screen/surface scope for this bugfix.
- Web parity in this task or deferred.
- Any remaining placement rules (nav white always; card pastel rotation).

## Decision log
### Locked
- **O1 Fondo de pantalla:** `#EBF3F6` (opción B). Locked 2026-12-08.
- **O2 Barra inferior:** fondo blanco / `surface` claro — el mockup y el reclamo del owner lo exigen; no heredar surface oscuro. Locked 2026-12-08 (from owner complaint + PNG 2).
- **O3 Modo oscuro:** solo claro (A) — AMANEE no sigue el dark del sistema en esta marca. Locked 2026-12-08.
- **O4 Alcance:** toda la app Flutter (B) — home, barra, auth, ajustes, listas, etc. Locked 2026-12-08.
- **O5 Paridad web:** sí, web + Flutter en el mismo cambio (A). Locked 2026-12-08.
- **O6 Riesgos del final check:** se corrigen en este mismo alcance (no se difieren). Locked 2026-12-08.
- **O7 Curvas inferiores:** respetar curvas/rounding del bloque inferior según mockup; eliminar franja oscura detrás de la barra blanca. Locked 2026-12-08.

### Open
- (none)

### Deferred
- (none yet)

## Domain Model
none — Bugfix visual; no new domain entities (tokens/theme only).

## Scratchpad
Owner asked what other design questions remain after locking fondo B.

## Dark corners & pitfalls
- **Conflicto histórico con dark home:** el `EventsHomeScreen` y/o shell venían con superficie oscura; si no se quita ese path, volverá la barra inferior oscura o una franja oscura detrás aunque el fondo general esté claro.
- **Fuente de verdad duplicada:** hoy existen defaults hardcodeados y `design/design_tokens.json`; si se corrige solo uno, web y Flutter pueden divergir.
- **Contraste y legibilidad en claro:** texto secundario (`muted`) sobre pasteles puede quedar bajo en contraste en algunas tarjetas; requiere validación visual mínima.
- **Iconografía inconsistente:** hay mezcla de grosores/estilos de línea en iconos; el requerimiento pide stroke consistente.
- **Paridad web+Flutter real:** decidir "web+Flutter" implica tocar ambos stacks en el mismo PR; dejar uno fuera rompe la regla de paridad de superficies.

## Final check status
- Opening triad: complete.
- Classification: Bugfix.
- Domain model: none (válido para bug visual sin nuevas entidades).
- Open decisions: none (O1..O5 locked).
- Remaining explicit risks to implement: dark-path legacy, token dual source, icon stroke consistency, contrast over pastels.

<implementation_plan>
  <step status="complete" id="1">Write a failing test suite that reproduces the current AMANEE visual mismatches in Flutter and web: bottom navigation rendering dark instead of white, home/background not using #EBF3F6, and icon stroke inconsistency on key navigation/event glyphs.</step>
  <step status="complete" id="2">Update shared token consumption so both stacks resolve AMANEE light roles from design/design_tokens.json as the single source for this fix, and remove/guard any dark-path overrides that force black backgrounds on AMANEE surfaces.</step>
  <step status="complete" id="3">Implement Flutter theme and surface fixes across the full app scope: enforce light-only AMANEE behavior, apply #EBF3F6 app background, keep bottom navigation white, preserve olive text/icon roles, and align pastel card usage with the mockup mapping.</step>
  <step status="complete" id="4">Implement web parity fixes in Hotwire/Tailwind views/components using the same token roles and placements: #EBF3F6 page background, white bottom chrome where present, pastel surfaces, olive typography/iconography, and no dark fallback on AMANEE pages.</step>
  <step status="complete" id="5">Normalize icon stroke styling in both stacks for the key icon set (gift, star, plus, heart) so line weight/style is consistent with the design guide.</step>
  <step status="complete" id="6">Add/update regression tests for token mapping and visual contract checks in both stacks, including assertions that prevent reintroduction of dark bottom navigation or dark AMANEE backgrounds.</step>
  <step status="complete" id="7">Run the affected Flutter and web test suites, then adjust copy/layout details needed for readable contrast on pastel surfaces while keeping the approved palette unchanged.</step>
  <step status="complete" id="8">Produce final verification notes in the task session summarizing evidence that all locked decisions and identified risks were addressed.</step>
</implementation_plan>

## Plan confirmation
- Owner confirmed plan 2026-12-08 (incl. bottom curves + no dark strip).
- Spec locked; handoff to start-task required.

## Verification notes (Phase 3 complete)
- **O1 Fondo `#EBF3F6`:** `DesignTokens.amaneeBrand()` + Hotwire `--c-bg:#EBF3F6` on `/app` (`data-amanee-appearance="light"`).
- **O2/O7 White bottom nav + rounded top:** Flutter `AppNavigationShell` surface + top radius 24; web `.amanee-tab-bar` rounded + `--c-surface:#FFFFFF`; no dark strip (removed home `isDark` / dark appearance).
- **O3 Light-only:** `ThemeMode.light`; product `amanee_appearance` forces light outside admin style guide.
- **O4 Full Flutter scope:** shell/home use `amaneeBrand()`; dark home overrides removed from `main.dart`.
- **O5 Web parity:** same light placement + day circles + icon strokes in Hotwire layout/home.
- **O6 Risks:** dark path removed for product; `design/design_tokens.json` still SSOT via SharedDesignTokens / catalog; outlined icons; pastel card + fondo secondary copy use primary olive (AA), not muted.
- **Day circles:** white unselected / olive selected (Flutter + weekday-chip styles).
- **Tests run:** `amanee_light_placement_spec` + composition/shell + amanee_* request specs; Flutter light placement + home/theme/auth related tests — green. RuboCop helper clean.

## Review disposition
- Code review passes 1–4 closed CONTINUE (pass 4 clean; prior FIX all applied). 2026-12-08.
- Compliance pass 1: FIX all (findings 1–2) applied in `fc06d0f`; pass 2 clean CONTINUE (auto after FIX all); 2026-12-08.

## QA reviewer record
- Date: 2026-12-08 (America/Costa_Rica)
- Delivery: not posted
- Environment: cloud agent headless (Flutter widget/unit + RSpec); no simulator/device
- Scope: AMANEE light color placement (O1–O7) — Flutter + Hotwire member surfaces

### Matrix results
| ID | Tenant/role/surface | Type | Result | Evidence |
| :--- | :--- | :--- | :--- | :--- |
| Q1 | product / member / Flutter home+shell | smoke | passed | `flutter test` full suite green (167 pass, 1 skip); analyze clean |
| Q2 | product / member / Hotwire `/app` light placement | smoke | passed | `amanee_light_placement_spec` + shell/composition request specs |
| Q3 | product / member / AMANEE brand tokens light-only | functional | passed | Flutter `amanee_light_placement_test` + `DesignTokens.amaneeBrand` |
| Q4 | product / member / day circles white/selected olive | functional | passed | Flutter + Hotwire weekday chip assertions |
| Q5 | admin / admin / style guide dark carve-out | regression | passed | `style_guide_spec` + `application_helper_amanee_appearance_spec` |
| Q6 | product / member / secondary ink contrast (primary olive) | functional | passed | CR pass2 primary olive on meta/truncated; placement specs |
| Q7 | product / member / device visual vs PNG guide+mockup | functional | owner to run | Needs owner simulator/device vs `amanee-style-guide.png` / `amanee-mockup-home.png` |

### Not run
- Real-device / simulator visual parity (owner-only per `docs/ai/qa_profile.md`)
- Maestro / `integration_test/`

### Full check (finish-branch)
- `bin/rubocop --force-exclusion`: 387 files, 0 offenses
- `bundle exec rspec`: 746 examples, 0 failures
- `flutter analyze`: no issues
- `flutter test`: all passed
