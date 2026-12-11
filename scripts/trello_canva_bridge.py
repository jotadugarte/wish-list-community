#!/usr/bin/env python3
"""Trello -> Canva export bridge (cloud-agent friendly).

WLC-65. Owner intent: when a card lands in **Backlog** on board
"Estatus Amanee App" with a Canva link, treat it as design work for the agent.
Export every page (PNG by default), keep page order, and attach Ñata page
labels when available (Connect REST does not expose Canva page titles; labels
are parsed from the Trello card text or supplied via --page-label).

Never commit tokens. Never paste secrets into chat.

Env (Canva):
  CANVA_CLIENT_ID, CANVA_CLIENT_SECRET, CANVA_REFRESH_TOKEN
  Optional: CANVA_ACCESS_TOKEN, CANVA_EXPORT_ROOT, CANVA_TOKEN_DIR (~/.canva-amanee)

Env (Trello):
  TRELLO_API_KEY, TRELLO_TOKEN
  Optional: TRELLO_BOARD_ID (default AREElXrP), TRELLO_BACKLOG_LIST (default Backlog)

design_id parser rules:
  1) canva.com/design/<ID>/... URLs (http/https, optional www)
  2) Bare IDs matching DA[A-Za-z0-9_-]{6,}
  3) Sources: card name/desc, comments, attachment url/name, checklist items

page label parser rules (optional, from card text):
  - "page 1 = Dashboard", "página 1: Login", "1. Dashboard", "pág 1 - Home"
  - Labels are written into manifest.json and used in filenames when present

Usage (prefer bash wrapper on cloud agents):
  ./scripts/trello_canva_bridge.sh refresh
  ./scripts/trello_canva_bridge.sh export --design-id DAHc5ksKnoE
  ./scripts/trello_canva_bridge.sh from-trello --card <id|url|shortLink>
  ./scripts/trello_canva_bridge.sh watch-backlog            # list Backlog+Canva
  ./scripts/trello_canva_bridge.sh watch-backlog --export   # export each hit
"""

from __future__ import annotations

import argparse
import base64
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

CANVA_TOKEN_URL = "https://api.canva.com/rest/v1/oauth/token"
CANVA_EXPORTS_URL = "https://api.canva.com/rest/v1/exports"
CANVA_DESIGN_URL = "https://api.canva.com/rest/v1/designs"
TRELLO_API = "https://api.trello.com/1"
DEFAULT_BOARD_ID = "AREElXrP"
DEFAULT_BACKLOG_LIST = "Backlog"
DEFAULT_STORE_EXPORT_ROOT = Path(
    "/cursor/stores/bc-32a5179f-cc50-4940-94d7-70abc32641c4/media/canva-exports"
)

CANVA_URL_RE = re.compile(
    r"(?:https?://)?(?:www\.)?canva\.com/design/([A-Za-z0-9_-]+)",
    re.IGNORECASE,
)
BARE_DESIGN_ID_RE = re.compile(r"\b(DA[A-Za-z0-9_-]{6,})\b")
TRELLO_CARD_URL_RE = re.compile(
    r"(?:https?://)?(?:www\.)?trello\.com/c/([A-Za-z0-9]+)",
    re.IGNORECASE,
)
# Ñata-style page labels written on the Trello card.
PAGE_LABEL_RE = re.compile(
    r"(?im)^\s*(?:(?:page|página|pagina|pág\.?|pag\.?)\s*)?(\d{1,3})\s*"
    r"(?:=|:|-|–|—|\.)\s*(.+?)\s*$"
)


def eprint(*args: object) -> None:
    print(*args, file=sys.stderr)


def token_dir() -> Path:
    raw = os.environ.get("CANVA_TOKEN_DIR")
    if raw:
        return Path(raw).expanduser()
    return Path.home() / ".canva-amanee"


def export_root() -> Path:
    raw = os.environ.get("CANVA_EXPORT_ROOT")
    if raw:
        return Path(raw).expanduser()
    if DEFAULT_STORE_EXPORT_ROOT.parent.exists():
        return DEFAULT_STORE_EXPORT_ROOT
    return token_dir() / "exports"


def board_id() -> str:
    return (os.environ.get("TRELLO_BOARD_ID") or DEFAULT_BOARD_ID).strip()


def backlog_list_name() -> str:
    return (os.environ.get("TRELLO_BACKLOG_LIST") or DEFAULT_BACKLOG_LIST).strip()


def http_json(
    method: str,
    url: str,
    *,
    headers: dict[str, str] | None = None,
    data: bytes | None = None,
    form: dict[str, str] | None = None,
) -> dict | list:
    hdrs = dict(headers or {})
    body = data
    if form is not None:
        body = urllib.parse.urlencode(form).encode("utf-8")
        hdrs.setdefault("Content-Type", "application/x-www-form-urlencoded")
    req = urllib.request.Request(url, data=body, headers=hdrs, method=method)
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            raw = resp.read()
            if not raw:
                return {}
            return json.loads(raw.decode("utf-8"))
    except urllib.error.HTTPError as err:
        detail = err.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"HTTP {err.code} {method} {url}: {detail}") from err


def extract_design_ids(*texts: str) -> list[str]:
    found: list[str] = []
    seen: set[str] = set()

    def add(design_id: str) -> None:
        if design_id not in seen:
            seen.add(design_id)
            found.append(design_id)

    for text in texts:
        if not text:
            continue
        for match in CANVA_URL_RE.finditer(text):
            add(match.group(1))
        for match in BARE_DESIGN_ID_RE.finditer(text):
            add(match.group(1))
    return found


def extract_page_labels(*texts: str) -> dict[int, str]:
    """Map 1-based page number -> label from free text (Trello card notes)."""
    labels: dict[int, str] = {}
    for text in texts:
        if not text:
            continue
        for match in PAGE_LABEL_RE.finditer(text):
            num = int(match.group(1))
            label = match.group(2).strip().strip(".-–—:")
            # Ignore lines that are really Canva URLs / design ids.
            if not label or CANVA_URL_RE.search(label) or BARE_DESIGN_ID_RE.fullmatch(label):
                continue
            if len(label) > 80:
                continue
            labels[num] = label
    return labels


def sanitize_filename(label: str) -> str:
    cleaned = re.sub(r"[^\w\-]+", "_", label, flags=re.UNICODE).strip("_")
    return cleaned[:60] or "page"


def resolve_refresh_token() -> str:
    path = token_dir() / "refresh_token.txt"
    if path.is_file():
        value = path.read_text(encoding="utf-8").strip()
        if value:
            return value
    env = (os.environ.get("CANVA_REFRESH_TOKEN") or "").strip()
    if env:
        return env
    raise RuntimeError(
        "Missing CANVA_REFRESH_TOKEN (env or ~/.canva-amanee/refresh_token.txt). "
        "Re-authorize with scripts/canva_oauth.ps1, then update the Cursor secret."
    )


def save_tokens(payload: dict) -> Path:
    out = token_dir()
    out.mkdir(parents=True, exist_ok=True)
    (out / "tokens.json").write_text(
        json.dumps(
            {
                "token_type": payload.get("token_type"),
                "expires_in": payload.get("expires_in"),
                "scope": payload.get("scope"),
                "saved_at": int(time.time()),
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )
    access = payload.get("access_token")
    if access:
        (out / "access_token.txt").write_text(access, encoding="utf-8")
    refresh = payload.get("refresh_token")
    if refresh:
        (out / "refresh_token.txt").write_text(refresh, encoding="utf-8")
        eprint(
            "WARN: Canva rotated refresh_token. Update Cursor secret CANVA_REFRESH_TOKEN "
            f"from {out / 'refresh_token.txt'} (do not paste into chat)."
        )
    return out


def refresh_access_token() -> str:
    client_id = (os.environ.get("CANVA_CLIENT_ID") or "").strip()
    client_secret = (os.environ.get("CANVA_CLIENT_SECRET") or "").strip()
    if not client_id or not client_secret:
        raise RuntimeError("Set CANVA_CLIENT_ID and CANVA_CLIENT_SECRET.")

    refresh = resolve_refresh_token()
    basic = base64.b64encode(f"{client_id}:{client_secret}".encode("ascii")).decode("ascii")
    try:
        payload = http_json(
            "POST",
            CANVA_TOKEN_URL,
            headers={"Authorization": f"Basic {basic}"},
            form={"grant_type": "refresh_token", "refresh_token": refresh},
        )
    except RuntimeError as err:
        msg = str(err)
        if "invalid_grant" in msg or "revoked" in msg:
            raise RuntimeError(
                "Canva refresh failed (token lineage revoked or invalid). "
                "Owner must re-run scripts/canva_oauth.ps1 and update CANVA_REFRESH_TOKEN. "
                f"Details: {msg}"
            ) from err
        raise

    assert isinstance(payload, dict)
    access = payload.get("access_token")
    if not access:
        raise RuntimeError("Canva token response missing access_token.")
    save_tokens(payload)
    eprint(f"Refreshed Canva access token (expires_in={payload.get('expires_in')}).")
    return str(access)


def get_access_token(*, force_refresh: bool = False) -> str:
    if not force_refresh:
        env = (os.environ.get("CANVA_ACCESS_TOKEN") or "").strip()
        if env:
            return env
        path = token_dir() / "access_token.txt"
        if path.is_file():
            value = path.read_text(encoding="utf-8").strip()
            if value:
                return value
    return refresh_access_token()


def fetch_design_pages_meta(design_id: str, token: str) -> list[dict]:
    """Preview Connect endpoint — page numbers/ids, not Canva page titles."""
    try:
        payload = http_json(
            "GET",
            f"{CANVA_DESIGN_URL}/{urllib.parse.quote(design_id)}/pages?offset=1&limit=200",
            headers={"Authorization": f"Bearer {token}"},
        )
    except RuntimeError as err:
        eprint(f"WARN: could not fetch design pages metadata: {err}")
        return []
    assert isinstance(payload, dict)
    items = payload.get("items") or []
    return list(items) if isinstance(items, list) else []


def export_design(
    design_id: str,
    *,
    fmt: str = "png",
    out_dir: Path | None = None,
    page_labels: dict[int, str] | None = None,
    source: dict | None = None,
) -> list[Path]:
    if not re.fullmatch(r"[A-Za-z0-9_-]+", design_id):
        raise RuntimeError(f"Invalid design_id: {design_id!r}")

    token = get_access_token()
    dest = out_dir or (export_root() / design_id)
    dest.mkdir(parents=True, exist_ok=True)
    labels = dict(page_labels or {})

    pages_meta = fetch_design_pages_meta(design_id, token)

    # Export ALL pages; Connect returns urls sorted by page order.
    create = http_json(
        "POST",
        CANVA_EXPORTS_URL,
        headers={
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
        },
        data=json.dumps({"design_id": design_id, "format": {"type": fmt}}).encode("utf-8"),
    )
    assert isinstance(create, dict)
    job = create.get("job") or create
    job_id = job.get("id")
    if not job_id:
        raise RuntimeError(f"Export create missing job id: {create}")

    eprint(f"Export job {job_id} for {design_id} ({fmt}) — all pages ...")
    result: dict = {}
    status = "in_progress"
    for _ in range(40):
        time.sleep(2)
        polled = http_json(
            "GET",
            f"{CANVA_EXPORTS_URL}/{urllib.parse.quote(str(job_id))}",
            headers={"Authorization": f"Bearer {token}"},
        )
        assert isinstance(polled, dict)
        result = polled
        job = result.get("job") or result
        status = job.get("status") or "unknown"
        eprint(f"  status: {status}")
        if status in ("success", "failed"):
            break

    if status != "success":
        raise RuntimeError(f"Export failed or timed out: {json.dumps(result)[:800]}")

    urls = (result.get("job") or result).get("urls") or []
    if not urls:
        raise RuntimeError("Export succeeded but returned no urls.")

    saved: list[Path] = []
    manifest_pages: list[dict] = []
    for index, url in enumerate(urls, start=1):
        label = labels.get(index)
        if label:
            filename = f"page_{index:02d}_{sanitize_filename(label)}.{fmt}"
        else:
            filename = f"page_{index:02d}.{fmt}"
        path = dest / filename
        req = urllib.request.Request(url, method="GET")
        with urllib.request.urlopen(req, timeout=120) as resp:
            path.write_bytes(resp.read())
        saved.append(path)
        meta = next((p for p in pages_meta if p.get("page_number") == index), {})
        manifest_pages.append(
            {
                "page_number": index,
                "label": label,
                "file": path.name,
                "canva_page_id": meta.get("id"),
                "dimensions": meta.get("dimensions"),
            }
        )
        print(str(path))

    manifest = {
        "design_id": design_id,
        "format": fmt,
        "exported_at": int(time.time()),
        "page_count": len(saved),
        "note": (
            "Canva Connect REST does not expose in-editor page titles; "
            "labels come from Trello card text / --page-label. urls are page order."
        ),
        "source": source or {},
        "pages": manifest_pages,
    }
    (dest / "manifest.json").write_text(
        json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    eprint(f"Wrote {dest / 'manifest.json'}")
    eprint(f"Done. {len(saved)} page(s) under {dest}")
    return saved


def trello_get(path: str, **query: str) -> object:
    key = (os.environ.get("TRELLO_API_KEY") or "").strip()
    token = (os.environ.get("TRELLO_TOKEN") or "").strip()
    if not key or not token:
        raise RuntimeError("Set TRELLO_API_KEY and TRELLO_TOKEN.")
    q = {"key": key, "token": token, **query}
    url = f"{TRELLO_API}/{path}?{urllib.parse.urlencode(q)}"
    return http_json("GET", url)


def parse_trello_card_ref(ref: str) -> str:
    ref = ref.strip()
    match = TRELLO_CARD_URL_RE.search(ref)
    if match:
        return match.group(1)
    if re.fullmatch(r"[A-Za-z0-9]+", ref):
        return ref
    raise RuntimeError(f"Unrecognized Trello card id/url: {ref!r}")


def gather_card_texts(card_ref: str) -> tuple[dict, list[str]]:
    card_id = parse_trello_card_ref(card_ref)
    card = trello_get(
        f"cards/{urllib.parse.quote(card_id)}",
        fields="name,desc,shortUrl,url,id,shortLink,idList",
    )
    assert isinstance(card, dict)
    texts: list[str] = [card.get("desc") or "", card.get("name") or ""]

    attachments = trello_get(f"cards/{urllib.parse.quote(card['id'])}/attachments")
    if isinstance(attachments, list):
        for att in attachments:
            texts.append(att.get("url") or "")
            texts.append(att.get("name") or "")

    actions = trello_get(
        f"cards/{urllib.parse.quote(card['id'])}/actions",
        filter="commentCard",
        fields="data,type",
        limit="100",
    )
    if isinstance(actions, list):
        for action in actions:
            data = action.get("data") or {}
            texts.append(data.get("text") or "")

    checklists = trello_get(f"cards/{urllib.parse.quote(card['id'])}/checklists")
    if isinstance(checklists, list):
        for checklist in checklists:
            for item in checklist.get("checkItems") or []:
                texts.append(item.get("name") or "")

    return card, texts


def find_backlog_list_id(board: str, list_name: str) -> str:
    lists = trello_get(f"boards/{urllib.parse.quote(board)}/lists", fields="name,id,closed")
    assert isinstance(lists, list)
    wanted = list_name.casefold()
    for item in lists:
        if (item.get("name") or "").casefold() == wanted and not item.get("closed"):
            return str(item["id"])
    names = ", ".join(str(i.get("name")) for i in lists)
    raise RuntimeError(f"List {list_name!r} not found on board {board}. Have: {names}")


def list_backlog_canva_cards() -> list[dict]:
    list_id = find_backlog_list_id(board_id(), backlog_list_name())
    cards = trello_get(
        f"lists/{urllib.parse.quote(list_id)}/cards",
        fields="name,desc,shortUrl,url,id,shortLink",
        attachments="true",
    )
    assert isinstance(cards, list)
    hits: list[dict] = []
    for card in cards:
        texts = [card.get("desc") or "", card.get("name") or ""]
        for att in card.get("attachments") or []:
            texts.append(att.get("url") or "")
            texts.append(att.get("name") or "")
        # Comments/checklists: fetch only when a quick URL hit is possible OR always for accuracy.
        # Prefer accuracy for Backlog (usually small).
        full_card, full_texts = gather_card_texts(card["id"])
        design_ids = extract_design_ids(*full_texts)
        if not design_ids:
            continue
        labels = extract_page_labels(*full_texts)
        hits.append(
            {
                "card": {
                    "id": full_card.get("id"),
                    "name": full_card.get("name"),
                    "shortLink": full_card.get("shortLink"),
                    "shortUrl": full_card.get("shortUrl"),
                    "url": full_card.get("url"),
                },
                "design_ids": design_ids,
                "page_labels": {str(k): v for k, v in sorted(labels.items())},
            }
        )
    return hits


def parse_page_label_args(values: list[str] | None) -> dict[int, str]:
    labels: dict[int, str] = {}
    for raw in values or []:
        if "=" not in raw:
            raise RuntimeError(f"--page-label expects N=Label, got {raw!r}")
        num_s, label = raw.split("=", 1)
        labels[int(num_s.strip())] = label.strip()
    return labels


def cmd_refresh(_: argparse.Namespace) -> int:
    get_access_token(force_refresh=True)
    print(str(token_dir() / "access_token.txt"))
    return 0


def cmd_export(args: argparse.Namespace) -> int:
    out = Path(args.out_dir).expanduser() if args.out_dir else None
    labels = parse_page_label_args(args.page_label)
    export_design(args.design_id, fmt=args.format, out_dir=out, page_labels=labels)
    return 0


def cmd_from_trello(args: argparse.Namespace) -> int:
    card, texts = gather_card_texts(args.card)
    design_ids = extract_design_ids(*texts)
    labels = extract_page_labels(*texts)
    labels.update(parse_page_label_args(args.page_label))
    if args.design_id:
        design_ids = [args.design_id]
    if not design_ids:
        eprint(
            f"No Canva design_id on card {card.get('shortLink') or card.get('id')} "
            f"({card.get('name')}). Add canva.com/design/<ID>/... to desc/comments/attachments."
        )
        return 2

    eprint(f"Card: {card.get('name')} ({card.get('shortUrl') or card.get('id')})")
    eprint("design_ids: " + ", ".join(design_ids))
    if labels:
        eprint("page_labels: " + ", ".join(f"{n}={labels[n]}" for n in sorted(labels)))
    if args.dry_parse:
        for design_id in design_ids:
            print(design_id)
        return 0

    source = {
        "trello_card_id": card.get("id"),
        "trello_short_link": card.get("shortLink"),
        "trello_name": card.get("name"),
        "trello_url": card.get("shortUrl") or card.get("url"),
    }
    for design_id in design_ids:
        export_design(design_id, fmt=args.format, page_labels=labels, source=source)
    return 0


def cmd_watch_backlog(args: argparse.Namespace) -> int:
    hits = list_backlog_canva_cards()
    eprint(
        f"Board {board_id()} list {backlog_list_name()!r}: "
        f"{len(hits)} card(s) with Canva design link(s)."
    )
    if not hits:
        return 0

    if args.json:
        print(json.dumps(hits, indent=2, ensure_ascii=False))
    else:
        for hit in hits:
            card = hit["card"]
            eprint(
                f"- {card.get('shortLink')} | {card.get('name')} | "
                f"designs={','.join(hit['design_ids'])}"
            )
            if not args.export:
                for design_id in hit["design_ids"]:
                    print(design_id)

    if not args.export:
        return 0

    for hit in hits:
        labels = {int(k): v for k, v in (hit.get("page_labels") or {}).items()}
        source = {
            "trello_card_id": hit["card"].get("id"),
            "trello_short_link": hit["card"].get("shortLink"),
            "trello_name": hit["card"].get("name"),
            "trello_url": hit["card"].get("shortUrl") or hit["card"].get("url"),
            "trello_list": backlog_list_name(),
        }
        for design_id in hit["design_ids"]:
            export_design(design_id, fmt=args.format, page_labels=labels, source=source)
    return 0


def cmd_parse_text(args: argparse.Namespace) -> int:
    chunks: list[str] = list(args.text or [])
    if not chunks and not sys.stdin.isatty():
        chunks.append(sys.stdin.read())
    ids = extract_design_ids(*chunks)
    labels = extract_page_labels(*chunks)
    if args.labels:
        print(json.dumps({"design_ids": ids, "page_labels": {str(k): v for k, v in labels.items()}}, ensure_ascii=False))
    else:
        for design_id in ids:
            print(design_id)
    return 0 if ids else 2


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Refresh Canva tokens and export designs from Trello Backlog."
    )
    sub = parser.add_subparsers(dest="command", required=True)

    p_refresh = sub.add_parser("refresh", help="Refresh Canva access token from env secrets")
    p_refresh.set_defaults(func=cmd_refresh)

    p_export = sub.add_parser("export", help="Export all pages for one design_id")
    p_export.add_argument("--design-id", required=True)
    p_export.add_argument("--format", choices=("png", "pdf", "jpg"), default="png")
    p_export.add_argument("--out-dir", help="Output directory (default under CANVA_EXPORT_ROOT)")
    p_export.add_argument(
        "--page-label",
        action="append",
        default=[],
        help="Optional page label N=Name (repeatable), e.g. --page-label 1=Dashboard",
    )
    p_export.set_defaults(func=cmd_export)

    p_trello = sub.add_parser("from-trello", help="Parse/export Canva links on one Trello card")
    p_trello.add_argument("--card", required=True, help="Trello card id, shortLink, or URL")
    p_trello.add_argument("--design-id", help="Export only this design_id if multiple found")
    p_trello.add_argument("--format", choices=("png", "pdf", "jpg"), default="png")
    p_trello.add_argument("--page-label", action="append", default=[])
    p_trello.add_argument("--dry-parse", action="store_true")
    p_trello.set_defaults(func=cmd_from_trello)

    p_watch = sub.add_parser(
        "watch-backlog",
        help="List (or export) Backlog cards on Estatus Amanee App that have Canva links",
    )
    p_watch.add_argument("--export", action="store_true", help="Export every design found")
    p_watch.add_argument("--format", choices=("png", "pdf", "jpg"), default="png")
    p_watch.add_argument("--json", action="store_true", help="Print JSON summary to stdout")
    p_watch.set_defaults(func=cmd_watch_backlog)

    p_parse = sub.add_parser("parse", help="Parse design_ids (and optional labels) from text")
    p_parse.add_argument("--text", action="append", default=[])
    p_parse.add_argument("--labels", action="store_true", help="Also emit page labels as JSON")
    p_parse.set_defaults(func=cmd_parse_text)

    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    try:
        return int(args.func(args))
    except RuntimeError as err:
        eprint(f"ERROR: {err}")
        return 1


if __name__ == "__main__":
    sys.exit(main())
