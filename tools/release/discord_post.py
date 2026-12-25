#!/usr/bin/env python3
"""Posts prepared messages with a picture to channels of the SiCE Discord server.
Used by .github/workflows/discord-post.yml.

Usage: discord_post.py NAME... [--file FILE] [--link URL] [--dry-run]

The messages are in tools/discord/posts.json or in --file; --link adds an address below each. Each channel has its own webhook, whose secret
address is in the environment variable DISCORD_WEBHOOK_<CHANNEL>; needs only the Python standard
library. Sending a name twice posts it twice. --dry-run checks every webhook and picture, shows the
messages and sends nothing.
"""
import argparse
import json
import mimetypes
import os
import re
import sys
import urllib.error
import urllib.request
import uuid

from discord import AGENT, MAX_LENGTH, WEBHOOK

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")


def call(name, url, body=None, kind=None):
    """JSON from Discord. Messages name the post only, because the webhook address is secret."""
    headers = {"User-Agent": AGENT}
    if kind:
        headers["Content-Type"] = kind
    try:
        with urllib.request.urlopen(urllib.request.Request(url, body, headers), timeout=60) as answer:
            return json.load(answer)
    except urllib.error.HTTPError as error:
        sys.exit(f"::error::{name}: HTTP {error.code} {error.read(300).decode(errors='replace')}")
    except urllib.error.URLError as error:
        sys.exit(f"::error::{name}: {error.reason}")


def multipart(text, path):
    """The body and content type of a message with one attached file."""
    boundary = uuid.uuid4().hex
    payload = json.dumps({"content": text, "allowed_mentions": {"parse": []}})
    kind = mimetypes.guess_type(path)[0] or "application/octet-stream"
    with open(path, "rb") as file:
        picture = file.read()
    body = (f"--{boundary}\r\nContent-Disposition: form-data; name=\"payload_json\"\r\n"
            f"Content-Type: application/json\r\n\r\n{payload}\r\n"
            f"--{boundary}\r\nContent-Disposition: form-data; name=\"files[0]\"; "
            f"filename=\"{os.path.basename(path)}\"\r\nContent-Type: {kind}\r\n\r\n").encode()
    return body + picture + f"\r\n--{boundary}--\r\n".encode(), f"multipart/form-data; boundary={boundary}"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("names", nargs="+", help="names from posts.json, or all")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--file", default=os.path.join(ROOT, "tools", "discord", "posts.json"))
    parser.add_argument("--link")
    options = parser.parse_args()
    with open(options.file, encoding="utf-8") as file:
        posts = json.load(file)
    if options.link:
        for post in posts.values():
            post["text"] += f"\n<{options.link}>"
    names = list(posts) if options.names == ["all"] else options.names

    # Check everything first, so that a mistake does not leave half of the messages posted.
    ready = []
    for name in names:
        if name not in posts:
            sys.exit(f"::error::No post named {name!r} in {options.file}")
        post = posts[name]
        secret = "DISCORD_WEBHOOK_" + post["channel"].upper()
        webhook = os.environ.get(secret, "").strip()
        path = os.path.join(ROOT, post["image"])
        if not os.path.isfile(path) or "banksia" in path.lower() or len(post["text"]) > MAX_LENGTH:
            sys.exit(f"::error::{name}: picture missing or not allowed, or text too long")
        if not re.fullmatch(WEBHOOK, webhook):
            problem = f"{name}: the repository secret {secret} is missing or not a Discord webhook"
            if not options.dry_run:
                sys.exit("::error::" + problem)
            print("::warning::" + problem)
            webhook = ""
        ready.append((name, post["text"], path, webhook))

    for name, text, path, webhook in ready:
        print(f"{name}: {os.path.basename(path)}", text, "-" * 20, sep="\n")
        if options.dry_run:
            if webhook:
                print(f"::notice::{name}: Discord accepts the webhook \"{call(name, webhook)['name']}\"")
            continue
        call(name, webhook + "?wait=true", *multipart(text, path))
        print(f"::notice::{name}: posted")


if __name__ == "__main__":
    main()
