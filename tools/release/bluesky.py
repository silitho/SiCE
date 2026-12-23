#!/usr/bin/env python3
"""Announces a GitHub release on Bluesky. Used by .github/workflows/bluesky.yml.

Usage: bluesky.py release.json [--dry-run]

release.json is the answer of the GitHub API for one release. The environment variables
BLUESKY_HANDLE and BLUESKY_APP_PASSWORD hold the account; needs only the Python standard library.
A release that the account has already announced is not announced again. --dry-run prints the post,
checks the login if there is a password, and publishes nothing.
"""
import datetime
import json
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request

SERVER = "https://bsky.social/xrpc/"
POST = "app.bsky.feed.post"
MAX_LENGTH = 300  # characters in a post
TEXT = """SiCE {version} is out ♟️

A free classical chess engine with personalities and adjustable strength, for macOS, Linux and Windows.

Download and release notes below.

#ChessEngine #Chess #OpenSource"""


def call(method, token=None, body=None, **query):
    """One request to the Bluesky server. Ends the program with the server's message on an error."""
    url = SERVER + method + ("?" + urllib.parse.urlencode(query) if query else "")
    headers = {"User-Agent": "SiCE-release"}
    if token:
        headers["Authorization"] = "Bearer " + token
    data = None
    if body is not None:
        data = json.dumps(body).encode()
        headers["Content-Type"] = "application/json"
    try:
        with urllib.request.urlopen(urllib.request.Request(url, data, headers), timeout=30) as answer:
            return json.load(answer)
    except urllib.error.HTTPError as error:
        sys.exit(f"::error::{method}: HTTP {error.code} {error.read(300).decode(errors='replace')}")
    except urllib.error.URLError as error:
        sys.exit(f"::error::{method}: {error.reason}")


def build_post(release):
    """The post for this release, with clickable hashtags and a link card."""
    version = release["tag_name"].removeprefix("v")
    text = TEXT.format(version=version)
    if len(text) > MAX_LENGTH:
        sys.exit(f"::error::The post has {len(text)} characters, allowed are {MAX_LENGTH}")
    facets = []
    for tag in re.finditer(r"#(\w+)", text):
        start = len(text[:tag.start()].encode())  # Bluesky counts bytes, not characters
        facets.append({"index": {"byteStart": start, "byteEnd": start + len(tag[0].encode())},
                       "features": [{"$type": "app.bsky.richtext.facet#tag", "tag": tag[1]}]})
    return {
        "$type": POST,
        "text": text,
        "facets": facets,
        "langs": ["en"],
        "createdAt": datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds").replace("+00:00", "Z"),
        "embed": {"$type": "app.bsky.embed.external",
                  "external": {"uri": release["html_url"], "title": f"SiCE {version}",
                               "description": "Downloads and release notes on GitHub"}},
    }


def announced(session, uri):
    """True if one of the account's posts already links to this release."""
    cursor = {}
    while True:
        page = call("com.atproto.repo.listRecords", session["accessJwt"], repo=session["did"],
                    collection=POST, limit=100, **cursor)
        for record in page["records"]:
            if record["value"].get("embed", {}).get("external", {}).get("uri") == uri:
                return True
        if not page.get("cursor") or not page["records"]:
            return False
        cursor = {"cursor": page["cursor"]}


def main():
    arguments = [a for a in sys.argv[1:] if a != "--dry-run"]
    if len(arguments) != 1:
        sys.exit(__doc__)
    dry_run = "--dry-run" in sys.argv
    with open(arguments[0], encoding="utf-8") as file:
        release = json.load(file)
    if release["draft"] or release["prerelease"]:
        print("::notice::Drafts and pre-releases are not announced")
        return
    post = build_post(release)
    print(post["text"], post["embed"]["external"]["uri"], sep="\n\n")

    handle, password = os.environ["BLUESKY_HANDLE"], os.environ.get("BLUESKY_APP_PASSWORD", "").strip()
    if not password:
        print("::warning::Nothing posted: the repository secret BLUESKY_APP_PASSWORD is missing")
        return
    session = call("com.atproto.server.createSession", body={"identifier": handle, "password": password})
    if announced(session, post["embed"]["external"]["uri"]):
        print("::notice::This release has already been announced")
    elif dry_run:
        print("::notice::Dry run: the login works, nothing posted")
    else:
        answer = call("com.atproto.repo.createRecord", session["accessJwt"],
                      {"repo": session["did"], "collection": POST, "record": post})
        print(f"::notice::Posted: https://bsky.app/profile/{handle}/post/{answer['uri'].rsplit('/', 1)[-1]}")


if __name__ == "__main__":
    main()
