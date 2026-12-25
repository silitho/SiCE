#!/usr/bin/env python3
"""Announces a GitHub release or posts a text on Bluesky. Used by .github/workflows/bluesky.yml.

Usage: bluesky.py release.json [--dry-run]
       bluesky.py --text TEXT LINK [--image FILE] [--dry-run]

release.json is the answer of the GitHub API for one release. With --text the post is TEXT (\\n starts
a new line) and a card with title, description and preview image of the page LINK; --image shows
the picture FILE on the card instead. The environment
variables BLUESKY_HANDLE and BLUESKY_APP_PASSWORD hold the account; needs only the Python standard
library. The same release or the same text is not posted twice. --dry-run prints the post, checks
the login if there is a password, and publishes nothing.
"""
import datetime
import html.parser
import json
import mimetypes
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request

SERVER = "https://bsky.social/xrpc/"
POST = "app.bsky.feed.post"
MAX_LENGTH = 300  # characters in a post
MAX_IMAGE = 1_000_000  # bytes of a preview image
TEXT = """SiCE {version} is out ♟️

A free classical chess engine with personalities and adjustable strength, for macOS, Linux and Windows.

Download and release notes below.

#ChessEngine #Chess #OpenSource #ChessSky"""


def call(method, token=None, body=None, mime="application/json", **query):
    """One request to the Bluesky server. Ends the program with the server's message on an error."""
    url = SERVER + method + ("?" + urllib.parse.urlencode(query) if query else "")
    headers = {"User-Agent": "SiCE-release"}
    if token:
        headers["Authorization"] = "Bearer " + token
    data = None
    if body is not None:
        data = body if isinstance(body, bytes) else json.dumps(body).encode()
        headers["Content-Type"] = mime
    try:
        with urllib.request.urlopen(urllib.request.Request(url, data, headers), timeout=30) as answer:
            return json.load(answer)
    except urllib.error.HTTPError as error:
        sys.exit(f"::error::{method}: HTTP {error.code} {error.read(300).decode(errors='replace')}")
    except urllib.error.URLError as error:
        sys.exit(f"::error::{method}: {error.reason}")


class Page(html.parser.HTMLParser):
    """The og: tags of a web page, which describe its preview."""

    def __init__(self, link):
        super().__init__()
        self.tags = {}
        self.feed(download(link)[0].decode())

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == "meta" and (attrs.get("property") or "").startswith("og:"):
            self.tags.setdefault(attrs["property"][3:], attrs.get("content") or "")


def download(link):
    """Content and type of a web address."""
    if not link.startswith("https://"):
        sys.exit(f"::error::Not an https address: {link}")
    try:
        request = urllib.request.Request(link, headers={"User-Agent": "SiCE-release"})
        with urllib.request.urlopen(request, timeout=30) as answer:
            return answer.read(), answer.headers.get_content_type()
    except urllib.error.URLError as error:
        sys.exit(f"::error::{link}: {error}")


def release_post(release):
    """The post for this release."""
    version = release["tag_name"].removeprefix("v")
    return build_post(TEXT.format(version=version), release["html_url"], f"SiCE {version}",
                      "Downloads and release notes on GitHub")


def build_post(text, link, title, description):
    """A post with clickable hashtags and a link card."""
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
                  "external": {"uri": link, "title": title, "description": description}},
    }


def already_posted(session, post, is_release):
    """True if the account has a post with this text, or for a release one with this link."""
    def key(value):
        return value.get("embed", {}).get("external", {}).get("uri") if is_release else value.get("text")

    cursor = {}
    while True:
        page = call("com.atproto.repo.listRecords", session["accessJwt"], repo=session["did"],
                    collection=POST, limit=100, **cursor)
        for record in page["records"]:
            if key(record["value"]) == key(post):
                return True
        if not page.get("cursor") or not page["records"]:
            return False
        cursor = {"cursor": page["cursor"]}


def main():
    arguments = [a for a in sys.argv[1:] if a != "--dry-run"]
    dry_run = "--dry-run" in sys.argv
    own = None
    if "--image" in arguments[:-1]:
        at = arguments.index("--image")
        own = arguments[at + 1]
        del arguments[at:at + 2]
    is_release = len(arguments) == 1
    image = None
    if is_release:
        with open(arguments[0], encoding="utf-8") as file:
            release = json.load(file)
        if release["draft"] or release["prerelease"]:
            print("::notice::Drafts and pre-releases are not announced")
            return
        post = release_post(release)
    elif len(arguments) == 3 and arguments[0] == "--text":
        text, link = arguments[1].replace("\\n", "\n").strip(), arguments[2]
        tags = Page(link).tags
        post = build_post(text, link, tags.get("title", link), tags.get("description", ""))
        if own or tags.get("image"):
            if own:
                with open(own, "rb") as file:
                    image = file.read(), mimetypes.guess_type(own)[0] or ""
            else:
                image = download(tags["image"])
            if len(image[0]) > MAX_IMAGE or not image[1].startswith("image/"):
                sys.exit(f"::error::Not usable as preview image: {own or tags['image']}")
    else:
        sys.exit(__doc__)
    card = post["embed"]["external"]
    print(post["text"], "\n".join([card["uri"], card["title"], card["description"]]), sep="\n\n")
    if image:
        print(f"Preview image: {image[1]}, {len(image[0])} bytes")

    handle, password = os.environ["BLUESKY_HANDLE"], os.environ.get("BLUESKY_APP_PASSWORD", "").strip()
    if not password:
        print("::warning::Nothing posted: the repository secret BLUESKY_APP_PASSWORD is missing")
        return
    session = call("com.atproto.server.createSession", body={"identifier": handle, "password": password})
    if already_posted(session, post, is_release):
        print("::notice::Already posted, nothing to do")
    elif dry_run:
        print("::notice::Dry run: the login works, nothing posted")
    else:
        if image:
            card["thumb"] = call("com.atproto.repo.uploadBlob", session["accessJwt"], image[0], image[1])["blob"]
        answer = call("com.atproto.repo.createRecord", session["accessJwt"],
                      {"repo": session["did"], "collection": POST, "record": post})
        print(f"::notice::Posted: https://bsky.app/profile/{handle}/post/{answer['uri'].rsplit('/', 1)[-1]}")
        if os.environ.get("GITHUB_OUTPUT"):  # for the job that copies the post to Discord
            with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as file:
                file.write(f"uri={answer['uri']}\n")


if __name__ == "__main__":
    main()
