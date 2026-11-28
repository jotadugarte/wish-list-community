# Explore Session — Backlog v1 Activities: "don't repeat last year's gift" (optional)

**Skill:** explore-task  
**Classification:** Feature  
**Repo:** jotadugarte/wish-list-community  
**Base:** `origin/main` @ `d753cd7` (Merge PR #22 — Group Co-Gifting)  
**Started:** 2026-11-28 (America/Costa_Rica)  
**Status:** Phase 1 · Step 1.2 — opening triad recorded; **O1 OPEN** (await owner). No product code.  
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

### What don't we know?
- Qué tan grande es la **primera entrega** (aviso suave solo en actividades vs historial amplio vs aparcar) → **O1 OPEN**.
- Cómo se define “año pasado” / actividad relacionada; quién ve el recuerdo; spoilers vs privacidad del amigo secreto; si Path 2 sin gifter cuenta; etc. (cartas posteriores, una a una).

### What do we need to define?
- **O1** primero: cercar alcance de esta entrega (o aparcar).
- Luego resto de decisiones de producto (quién ve qué, cuándo aparece, qué cuenta como “mismo regalo”, avisos, outs).
- Domain Model + Final check + plan solo cuando el owner diga que la spec está completa.

## Classification
**Feature**

## Scope fence
_(pending O1)_

## Domain Model
_(Feature — populate before plan; empty until scope locks)_

## Decision log

### O1 — ¿Qué entra en esta primera entrega? — **OPEN**
**Context (product):** Hoy la app ya guarda regalos en actividades, pero no le recuerda a nadie “el año pasado le diste X”. El ROADMAP lo marca **opcional** y lo cuelga de **Activities**.

**Options (essay — presented to owner in Spanish, one card):**
- **A — Solo actividades, aviso suave:** cuando alguien va a regalar / mirar a su asignado en una actividad nueva, si el sistema ya sabe qué le regaló antes en otra actividad, se lo muestra en privado (web + app). Sin historial general fuera de actividades. Sin tocar confirmación de email ni precio-vs-link.
- **B — Historial más amplio:** también en listas personales / amistades (“qué le has regalado a esta persona”), no solo dentro de actividades. Más superficie, más decisiones de privacidad.
- **C — Aparcar:** dejarlo en backlog opcional y **no** construir ahora (seguir con email confirmation u otro ítem).

**Recommendation:** **A** — respeta el título del ROADMAP (Activities + optional), entrega valor concreto sin inflar el sprint, deja B/C como pivotes claros.

**Status:** OPEN — awaiting owner A / B / C (or free-form).

## Dark corners & pitfalls
_(Phase 1.3 — not yet)_

## Implementation plan
_(Phase 1.4 — not yet)_
