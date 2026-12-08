# ADR-0003: AMANEE product chrome is light-only

**Status:** Accepted  
**Date:** 2026-12-08

## Context and problem statement

AMANEE brand surfaces historically resolved a dark home/shell path (black fondo, dark bottom chrome) that conflicted with the Ñata light guide (fondo `#EBF3F6`, white bottom nav). The product needed a clear rule for whether member chrome follows system dark mode or stays light.

## Decision drivers

- Ñata PNG guide and mockup place product chrome on light fondo with white nav.
- Owner lock: product brand is light-only; admin style guide may still preview dark.
- Flutter and Hotwire must keep appearance parity on member surfaces.

## Considered options

1. **Follow system dark mode** — keep dual palettes for product chrome.
2. **Light-only product chrome (chosen)** — force light appearance for member Flutter/Hotwire; admin style guide retains dark preview.
3. **Per-screen overrides** — light home only; other member screens keep dark — rejected (full-app scope locked).

## Decision outcome

**Chosen option:** Option 2

Member product surfaces use light brand tokens (`DesignTokens.amaneeBrand()` / Hotwire light `amanee_appearance`) and `ThemeMode.light`. Admin `/admin/style_guide` may still preview dark. Secondary/meta ink on light fondo and pastels uses primary brand ink for WCAG AA (see SYSTEM_ARCHITECTURE Light Product Surface Ink).

### Positive consequences

- Matches Ñata placement; removes dark-strip regressions behind the white tab bar.
- One appearance contract across Flutter and Hotwire member chrome.

### Negative consequences

- System dark preference is ignored for product chrome (by design).
- Admin dark preview must stay explicitly carved out so light-only enforcement does not break the style guide.

## More information

Session locks O1–O7. PR #41. `REQ-ARCH-001`, `REQ-MOB-001`, `REQ-ADM-001`, `REQ-WISH-007`.
