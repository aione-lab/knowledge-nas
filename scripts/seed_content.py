#!/usr/bin/env python3
"""Create the initial Knowledge Hub structure through the BookStack REST API.

Reads content/seed/manifest.json and creates shelves, books and pages that do
not exist yet (matched by name). Existing items are left alone unless --update
is given, in which case seed pages are overwritten with the seed content (a new
revision is stored, so nothing is lost).

Pages are sent as HTML (converted from the Markdown seed files) so they open in
the WYSIWYG editor; if the python "markdown" package is missing, Markdown is
sent instead and BookStack converts it.

Prints a JSON summary on the last line: {"template_page_ids": [...],
"homepage": {"id": .., "slug": ..}} — scripts/seed-content.sh uses it to mark
templates and set the homepage (things the API cannot do).

Usage: seed_content.py --base https://host [--update]
Token: env KH_API_TOKEN_ID and KH_API_TOKEN_SECRET.
"""
import argparse
import json
import os
import ssl
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SEED = ROOT / "content" / "seed"

try:
    import markdown as _md  # type: ignore
except ImportError:  # pragma: no cover - depends on host packages
    _md = None


class Api:
    def __init__(self, base: str, token_id: str, secret: str, insecure: bool):
        self.base = base.rstrip("/") + "/api/"
        self.headers = {
            "Authorization": f"Token {token_id}:{secret}",
            "Content-Type": "application/json",
            "Accept": "application/json",
        }
        self.ctx = ssl._create_unverified_context() if insecure else None

    def call(self, method: str, path: str, body=None, query=None):
        url = self.base + path
        if query:
            url += "?" + urllib.parse.urlencode(query)
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(url, data=data, method=method, headers=self.headers)
        try:
            with urllib.request.urlopen(req, context=self.ctx, timeout=60) as resp:
                raw = resp.read()
        except urllib.error.HTTPError as err:
            detail = err.read().decode(errors="replace")[:500]
            sys.exit(f"API {method} {path} failed: HTTP {err.code} {detail}")
        return json.loads(raw) if raw else {}

    def find(self, kind: str, name: str, **extra):
        """First item of /api/<kind> whose name matches exactly (and extra fields)."""
        res = self.call("GET", kind, query={"filter[name]": name, "count": 100})
        for item in res.get("data", []):
            if item.get("name") == name and all(item.get(k) == v for k, v in extra.items()):
                return item
        return None


def page_body(file: str) -> dict:
    text = (SEED / file).read_text(encoding="utf-8")
    # The first "# Heading" duplicates the page name shown by BookStack.
    lines = text.splitlines()
    if lines and lines[0].startswith("# "):
        text = "\n".join(lines[1:]).lstrip("\n")
    if _md is not None:
        html = _md.markdown(text, extensions=["tables", "fenced_code", "sane_lists"])
        return {"html": html}
    return {"markdown": text}


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", required=True)
    ap.add_argument("--update", action="store_true", help="overwrite existing seed pages")
    ap.add_argument("--insecure", action="store_true", help="skip TLS verification (local self-signed)")
    args = ap.parse_args()

    token_id = os.environ.get("KH_API_TOKEN_ID", "")
    secret = os.environ.get("KH_API_TOKEN_SECRET", "")
    if not token_id or not secret:
        sys.exit("KH_API_TOKEN_ID / KH_API_TOKEN_SECRET not set")

    api = Api(args.base, token_id, secret, args.insecure)
    manifest = json.loads((SEED / "manifest.json").read_text(encoding="utf-8"))

    book_ids = {}
    template_ids = []
    homepage = None
    created = updated = 0

    for book in manifest["books"]:
        found = api.find("books", book["name"])
        if found:
            bid = found["id"]
        else:
            bid = api.call("POST", "books", {
                "name": book["name"],
                "description": book.get("description", ""),
                "tags": book.get("tags", []),
            })["id"]
            created += 1
            print(f"created book  {book['name']} (#{bid})")
        book_ids[book["name"]] = bid

        for prio, page in enumerate(book["pages"], start=1):
            found = api.find("pages", page["name"], book_id=bid)
            body = {"name": page["name"], "priority": prio, **page_body(page["file"])}
            if not found:
                pid = api.call("POST", "pages", {"book_id": bid, **body})["id"]
                created += 1
                print(f"created page  {book['name']} / {page['name']} (#{pid})")
            else:
                pid = found["id"]
                if args.update:
                    api.call("PUT", f"pages/{pid}", {**body, "changelog": "Cập nhật từ content/seed"})
                    updated += 1
                    print(f"updated page  {book['name']} / {page['name']} (#{pid})")
            if page.get("template"):
                template_ids.append(pid)
            if page.get("homepage"):
                slug = api.call("GET", f"pages/{pid}")["slug"]
                homepage = {"id": pid, "slug": slug}

    for shelf in manifest["shelves"]:
        wanted = [book_ids[n] for n in shelf.get("books", [])]
        found = api.find("shelves", shelf["name"])
        if not found:
            sid = api.call("POST", "shelves", {
                "name": shelf["name"],
                "description": shelf.get("description", ""),
                "books": wanted,
            })["id"]
            created += 1
            print(f"created shelf {shelf['name']} (#{sid})")
        elif wanted:
            current = [b["id"] for b in api.call("GET", f"shelves/{found['id']}").get("books", [])]
            missing = [b for b in wanted if b not in current]
            if missing:
                api.call("PUT", f"shelves/{found['id']}", {"books": current + missing})
                updated += 1
                print(f"linked books into shelf {shelf['name']}")

    print(f"done: {created} created, {updated} updated", file=sys.stderr)
    print(json.dumps({"template_page_ids": template_ids, "homepage": homepage}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
