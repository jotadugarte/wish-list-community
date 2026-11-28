<task_session>
  <metadata>
    <task_name>Validate price against link (best-effort)</task_name>
    <type>Feature</type>
    <req_id>REQ-ITEM-006 (extend — suggested price/currency in link preview; P3)</req_id>
    <roadmap_item>Backlog — Validate price against link (best-effort)</roadmap_item>
    <base_ref>origin/main @ d753cd7 (Merge PR #22 — Group Co-Gifting)</base_ref>
    <store_doc>/cursor/stores/bc-32a5179f-cc50-4940-94d7-70abc32641c4/docs/explore-v1-validate-price-against-link.md</store_doc>
    <owner_language>es-CR cotidiano; una carta a la vez; teléfono vs web primero</owner_language>
  </metadata>

  <execution_context>
    <active_skill>start-task</active_skill>
    <current_phase>3</current_phase>
    <current_step>3.3</current_step>
    <status>PHASE 3 COMPLETE — awaiting QA / finish-branch (do not start)</status>
    <feature_branch>cursor/v1-validate-price-against-link-3e48</feature_branch>
    <plan_confirmed_at>2026-11-28 America/Costa_Rica (owner CONFIRM PLAN)</plan_confirmed_at>
  </execution_context>

  <opening_triad>
    <know>
      - ROADMAP Backlog: **Validate price against link (best-effort)** (sin balas de detalle).
      - Ya existe pegar enlace de tienda → vista previa best-effort de **título e imagen** (`og:title` / `og:image`) con protección SSRF; **confirmar antes de guardar** (O3A / REQ-ITEM-006). Hoy **no** se lee ni sugiere precio desde el enlace.
      - El ítem ya tiene precio opcional (`price_cents` + `currency`); en actividades con presupuesto ese precio sí importa.
      - Varios enlaces de compra por ítem (`ItemLink`); la vista previa actual es de **un** URL a la vez.
      - Paridad web (Hotwire) + Flutter (misma capacidad). Prefs: español en cristiano; una O* a la vez; start-task hands-off después.
      - **O1 LOCKED A** (owner 2026-11-28, America/Costa_Rica): sugerir precio en la vista previa como título/foto; confirmar o cambiar antes de guardar; si no hay precio, a mano.
      - **O2 LOCKED A** (owner 2026-11-28, America/Costa_Rica): sugerir monto + moneda cuando el link trae ambos; si solo hay número, solo el monto.
      - **O3 LOCKED A** (owner 2026-11-28, America/Costa_Rica): cuenta el URL de la vista previa actual; al confirmar, ese monto/moneda pasan al formulario.
      - **O4 LOCKED A** (owner 2026-11-28, America/Costa_Rica): al editar, misma sugerencia de precio que al crear (vista previa → confirmar).
      - **O5 LOCKED A** (owner 2026-11-28, America/Costa_Rica): presupuesto de actividad no cambia la preview; reglas solo al guardar.
      - **O6 LOCKED A** (owner 2026-11-28, America/Costa_Rica): Share sheet = mismo flujo preview+precio+confirmar que pegar link.
    </know>
    <dont_know>
      - Nada material — Final check cerrado; parks aceptados.
    </dont_know>
    <need_to_define>
      - Owner **CONFIRM PLAN** → handoff a start-task (nuevo worker). Sin código en explore.
    </need_to_define>
  </opening_triad>

  <classification>Feature</classification>

  <decision_cards>
    <card id="O1" status="Locked A">
      <title>Al pegar el enlace de la tienda, ¿qué pasa con el precio?</title>
      <locked>A — sugerir en vista previa como título/foto; confirmar o cambiar; si no hay, a mano.</locked>
      <locked_at>2026-11-28 America/Costa_Rica (owner via coordinator)</locked_at>
    </card>
    <card id="O2" status="Locked A">
      <title>Si sugerimos el precio, ¿qué pasa con la moneda?</title>
      <locked>A — monto + moneda cuando el link trae ambos; si solo hay número, solo el monto.</locked>
      <locked_at>2026-11-28 America/Costa_Rica (owner via coordinator)</locked_at>
    </card>
    <card id="O3" status="Locked A">
      <title>Si el ítem tiene varios enlaces, ¿cuál precio se sugiere?</title>
      <locked>A — el URL de la vista previa actual gana; al confirmar, ese monto/moneda pasan al formulario.</locked>
      <locked_at>2026-11-28 America/Costa_Rica (owner via coordinator)</locked_at>
    </card>
    <card id="O4" status="Locked A">
      <title>Al editar un regalo ya guardado, ¿también sugerimos precio?</title>
      <locked>A — igual que al crear: cada preview sugiere monto/moneda; confirmas o cambias.</locked>
      <locked_at>2026-11-28 America/Costa_Rica (owner via coordinator)</locked_at>
    </card>
    <card id="O5" status="Locked A">
      <title>Si el precio sugerido se sale del presupuesto de la actividad, ¿qué pasa?</title>
      <locked>A — sugerimos igual; presupuesto solo al guardar.</locked>
      <locked_at>2026-11-28 America/Costa_Rica (owner via coordinator)</locked_at>
    </card>
    <card id="O6" status="Locked A">
      <title>Si compartes el producto desde la app de la tienda, ¿también sugerimos precio?</title>
      <locked>A — mismo flujo preview+precio+confirmar que pegar link.</locked>
      <locked_at>2026-11-28 America/Costa_Rica (owner via coordinator)</locked_at>
    </card>
  </decision_cards>

  <dark_corners_and_pitfalls>
    <corner id="DC1">Best-effort: muchas tiendas no exponen precio legible (anti-bot, JS-only, login wall). O1A ya dice: sin precio → a mano. No inventar scrapers frágiles por tienda en v1.</corner>
    <corner id="DC2">Moneda ambigua o símbolo solo (“$”) sin ISO: O2A dice sugerir solo monto si la moneda no es clara — no adivinar CRC vs USD.</corner>
    <corner id="DC3">Varios precios en la página (tachado / oferta / envío): tomar un único candidato best-effort documentado en impl; el humano confirma (O1A).</corner>
    <corner id="DC4">Confirm-before-persist sigue valiendo: preview nunca escribe price_cents/currency en el ítem hasta confirmar (extiende O3A / REQ-ITEM-006).</corner>
    <corner id="DC5">SSRF / timeouts / redirects: reutilizar protecciones actuales de OpenGraphPreview; fallar cerrado a campos vacíos.</corner>
    <corner id="DC6">Amigos / reserva / Secret Link: la sugerencia es solo en el formulario del dueño (crear/editar); no aparece como “precio oficial de la tienda” en vistas de terceros.</corner>
    <corner id="DC7">Hotwire + Flutter: misma capacidad (prefs); no partir web vs app.</corner>
    <park id="P1" status="Deferred">Mensaje extra cuando no hay precio (“no pudimos leerlo”) — opcional UX; O1A ya cubre silencio + a mano. Se puede pulir después sin cambiar locks.</park>
    <park id="P2" status="Implementation risk">Fuente concreta del scrape (og:price / product:price / JSON-LD Offer) — detalle de implementación + tests con HTML stub; no es decisión de producto.</park>
    <park id="P3" status="Implementation risk">REQ-ID: extender REQ-ITEM-006 vs REQ-ITEM-00x nuevo — se fija en el plan / sync-docs; tags son hard gate.</park>
    <open_remaining>Ninguna decisión de producto Open.</open_remaining>
    <final_check_resolution>ACCEPT parks (owner 2026-11-28 America/Costa_Rica, recommended). P1 Deferred; P2–P3 Implementation risks. Esquinas DC1–DC7 documentadas.</final_check_resolution>
  </dark_corners_and_pitfalls>

  <domain_model>
    <entity name="Item">
      <responsibility>Giftable unit with optional price_cents + currency (unchanged schema).</responsibility>
      <invariants>
        price_cents and currency still required together when either present;
        activity BudgetEnforcement unchanged (O5A — only on save);
        reservation/gift must not touch items.updated_at.
      </invariants>
    </entity>
    <entity name="LinkPreview">
      <responsibility>Best-effort synchronous preview DTO for one store URL (owner form / Share sheet).</responsibility>
      <invariants>
        Never persisted by fetch alone (confirm-before-persist);
        title/image_url/source_url as today;
        suggested_price_cents and suggested_currency optional/nullable;
        suggested_currency only when ISO-clear (else nil, amount may still suggest — O2A);
        empty on scrape/SSRF/timeout failure (DC1/DC5);
        current preview URL only (O3A).
      </invariants>
    </entity>
    <value_objects>
      ExternalUrl — existing http/https + SSRF-safe fetch;
      SuggestedMoney — optional pair (cents integer &gt;= 0, ISO 4217 currency or currency absent);
      ItemPriority / ImageDimensions — unchanged.
    </value_objects>
    <notes>Price lands on Item only via owner-confirmed form fields on create/update (same as manual entry), not a silent server write from preview. confirmed_preview continues to apply title/image only unless explicitly extended later; suggested money is client-applied to price fields then saved as price_cents/currency.</notes>
    <confirmed_at>2026-11-28 America/Costa_Rica — start-task 3.0 hands-off: ExternalUrl, SuggestedMoney, LinkPreview fields approved as explored; no renames.</confirmed_at>
  </domain_model>

  <working_notes>
    - Explore locked; owner CONFIRM PLAN 2026-11-28 America/Costa_Rica.
    - start-task hands-off on branch cursor/v1-validate-price-against-link-3e48.
    - Phase 3 COMPLETE 2026-11-28 America/Costa_Rica: steps 1–10 done.
    - Suites: backend 631 examples 0 failures; flutter analyze clean; flutter test 120 passed.
    - Pushed branch. Do not finish-branch until owner asks. Ask QA next.
  </working_notes>

  <lock_checklist>
    <item status="pass">Opening triad recorded</item>
    <item status="pass">Classification Feature</item>
    <item status="pass">Domain Model populated</item>
    <item status="pass">Final check done; dark corners DC1–DC7 recorded</item>
    <item status="pass">Every open Q answered, deferred (P1), or impl risk (P2–P3); O1–O6 Locked A; ACCEPT parks</item>
    <item status="n/a">Behaviour matrix offer — docs/core/BEHAVIOUR_MATRIX.md already exists</item>
  </lock_checklist>

  <implementation_plan>
    <step id="1" status="complete">Write failing service specs for OpenGraphPreview price extraction from stubbed HTML: og:price:amount + og:price:currency / product:price:* / single clear JSON-LD Offer; amount without clear ISO currency → cents present, currency empty; ambiguous multi-price / no price / SSRF → empty suggestions; never live HTTP. Trace [REQ-ITEM-006] extended (P3: extend existing REQ, no new ID). O1A O2A DC1–DC3 DC5 P2.</step>
    <step id="2" status="complete">Implement best-effort price/currency parse inside OpenGraphPreview (reuse SSRF/timeout/redirect rules) until step 1 green. Return suggested_price_cents (int or null) and suggested_currency (string or null) alongside title/image_url/source_url.</step>
    <step id="3" status="complete">Write failing request specs for POST /api/v1/link_previews JSON shape including suggested_price_cents / suggested_currency (null when absent); auth + rate-limit + invalid URL unchanged. Trace [REQ-ITEM-006], BM-ITEM-006 extension.</step>
    <step id="4" status="complete">Wire LinkPreviewsController / serializer payload until step 3 green (still no persist).</step>
    <step id="5" status="complete">Write failing Flutter unit/widget tests: LinkPreview parses new fields; ItemFormScreen create+edit on preview confirm fills price/currency controllers from suggestion (O4A); second preview URL replaces suggestion (O3A); empty suggestion leaves fields as-is for manual entry (O1A); Share sheet path uses same preview+confirm (O6A). Trace [REQ-MOB-001], [REQ-MOB-002].</step>
    <step id="6" status="complete">Implement Flutter ItemFormScreen + ShareIntent/coordinator wiring until step 5 green (headless/fakes; DesignTokens defaults).</step>
    <step id="7" status="complete">Write failing Hotwire member (and activity item if same form pattern) request/system specs: owner can request link preview and confirm suggested price into the item form fields before save; budget still only enforced on save (O5A); guests/non-owners cannot preview. Trace [REQ-ITEM-006], parity prefs.</step>
    <step id="8" status="complete">Implement Hotwire preview+confirm price UX until step 7 green (same capability as Flutter; no Nata retokenize).</step>
    <step id="9" status="complete">Update living docs only as needed for start-task truth: SPEC Item/LinkPreview + REQ-ITEM-006 wording for suggested price confirm; API_CONTRACT link_previews fields; DATA_FLOW_MAP / SYSTEM_ARCHITECTURE note; BEHAVIOUR_MATRIX new/extended BM-ITEM rows (planned→automated). Do not mark ROADMAP Backlog item Done in this plan.</step>
    <step id="10" status="complete">Run full backend RSpec + flutter analyze / flutter test; fix until green. End of start-task implementation scope.</step>
  </implementation_plan>
</task_session>


## QA reviewer record — 2026-11-28 Validate price against link (America/Costa_Rica)

**Delivery:** not posted

```
Wish List Community — Validate price against link QA reviewer record
Branch: cursor/v1-validate-price-against-link-3e48
When: 2026-11-28 America/Costa_Rica
Environment: cloud headless (Ruby 3.4.13, Flutter stable, Postgres test DB)
Profile: docs/ai/qa_profile.md

Prerequisites: Flutter ready; Ruby/bundle ready; Postgres test DB ready; WebMock for OG (no live storefronts).

Results:
- QA-VP-01 flutter analyze: PASSED
- QA-VP-02 smoke OpenGraph + API + Hotwire link_previews: PASSED (18 examples)
- QA-VP-03..06 service/API/Hotwire price preview + form fields: PASSED (covered by same specs)
- QA-VP-07 Flutter link_preview_price_test: PASSED (6 tests)
- QA-VP-08 Full RSpec: PASSED (631 examples, 0 failures)
- QA-VP-09 Full Flutter test: PASSED (120 tests)
- QA-VP-10 es locale form strings in widget tests: PASSED
- QA-VP-11 real Share sheet / live store: NOT RUN (owner-device deferred per prefs)
- QA-VP-12 real-browser Stimulus click: NOT RUN (owner-device deferred per prefs)

Product bugs: none.
```


## Review disposition

- **Code review pass 1 (2026-11-28 America/Costa_Rica):** Finding 1 CRC whole-number ×100 — **ACCEPT**. SCHEMA + Hotwire label treat `price_cents` as integer cents/centavos; Open Graph `price:amount` is major units, so `2500` CRC → `250000` cents is correct. Activity fixtures using small CRC integers are pre-existing toy scale, not a preview bug.
- Code review CLOSED with CONTINUE (owner: continue finish-branch through Draft+ROADMAP).

