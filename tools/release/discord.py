#!/usr/bin/env python3
"""Copies the Bluesky posts of SiCE to a Discord channel. Used by .github/workflows/discord.yml.

Usage: discord.py state.json [--since YYYY-MM-DD] [--expect URI] [--dry-run]

state.json remembers which posts are already in the channel; it is read and, after every message,
written. The first run has no such file and needs --since: older posts are left out for good. The
environment variable BLUESKY_HANDLE names the account, DISCORD_WEBHOOK_URL is the secret address of
the channel; needs only the Python standard library. Replies and reposts are not copied. --expect
names a post made just now: Bluesky lists it after some seconds, and without it the program fails.
--dry-run checks the access to Discord, shows the messages and sends nothing.

tools/announce/discord.json can give a post its own wording for Discord: a message whose "post" is the
beginning of the Bluesky text is sent with "text" instead, and with the pictures of the post.
"""
import argparse
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

FEED = "https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed?"
WEBHOOK = r"https://(\w+\.)?discord(app)?\.com/api/(v\d+/)?webhooks/\d+/[\w-]+"
AGENT = "DiscordBot (https://github.com/silitho/SiCE, 1.0)"  # Discord wants this form
MAX_LENGTH = 2000  # characters in a Discord message
WAIT = 5  # seconds between two looks for an expected post
OWN_TEXTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "announce", "discord.json")


def fetch(name, url, body=None):
    """JSON from a server. Messages name the server only, because the webhook address is secret."""
    data = None if body is None else json.dumps(body).encode()
    request = urllib.request.Request(url, data, {"User-Agent": AGENT, "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(request, timeout=30) as answer:
            return json.load(answer)
    except urllib.error.HTTPError as error:
        sys.exit(f"::error::{name}: HTTP {error.code} {error.read(300).decode(errors='replace')}")
    except urllib.error.URLError as error:
        sys.exit(f"::error::{name}: {error.reason}")


def own_posts(handle):
    """The newest posts of the account, the oldest first."""
    query = urllib.parse.urlencode({"actor": handle, "filter": "posts_no_replies", "limit": 100})
    feed = fetch("Bluesky", FEED + query)["feed"]
    posts = [entry["post"] for entry in feed if "reason" not in entry and "reply" not in entry["post"]["record"]]
    return sorted(posts, key=lambda post: post["record"]["createdAt"])


def own_text(post):
    """The prepared Discord wording for this post, or None."""
    if not os.path.exists(OWN_TEXTS):
        return None
    with open(OWN_TEXTS, encoding="utf-8") as file:
        texts = json.load(file)
    return next((t["text"] for t in texts if post["record"]["text"].startswith(t["post"])), None)


def message(post, handle):
    """The Discord message for a post: the same text, links written out, pictures attached."""
    text = post["record"]["text"].encode()  # Bluesky counts bytes
    for facet in sorted(post["record"].get("facets", []), key=lambda f: -f["index"]["byteStart"]):
        for feature in facet["features"]:
            if feature["$type"] == "app.bsky.richtext.facet#link":
                text = text[:facet["index"]["byteStart"]] + feature["uri"].encode() + text[facet["index"]["byteEnd"]:]
    text = text.decode()
    embed = post.get("embed", {})
    link = embed.get("external", {}).get("uri")
    images = [{"image": {"url": image["fullsize"]}} for image in embed.get("images", [])]
    if embed and not link and not images:  # a video or a quoted post: only Bluesky can show it
        link = f"https://bsky.app/profile/{handle}/post/{post['uri'].rsplit('/', 1)[-1]}"
    own = own_text(post)
    if own:
        text = own
    elif link and link not in text:
        text += "\n\n" + link  # Discord makes the preview card itself
    return {"content": text.strip()[:MAX_LENGTH], "embeds": images, "allowed_mentions": {"parse": []}}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("state")
    parser.add_argument("--since", default="")
    parser.add_argument("--expect", default="")
    parser.add_argument("--dry-run", action="store_true")
    options = parser.parse_args()

    webhook, handle = os.environ.get("DISCORD_WEBHOOK_URL", "").strip(), os.environ["BLUESKY_HANDLE"]
    if not webhook:
        print("::warning::Nothing sent: the repository secret DISCORD_WEBHOOK_URL is missing")
        return
    if not re.fullmatch(WEBHOOK, webhook):
        sys.exit("::error::The secret DISCORD_WEBHOOK_URL is not the address of a Discord webhook")
    if os.path.exists(options.state):
        with open(options.state, encoding="utf-8") as file:
            state = json.load(file)
    elif re.fullmatch(r"\d{4}-\d\d-\d\d", options.since):
        state = {"since": options.since, "copied": []}
    else:
        sys.exit("::error::No record of the copied posts. Start the workflow by hand with a date in 'since'.")

    posts = own_posts(handle)
    for _ in range(24):
        if not options.expect or options.expect in [post["uri"] for post in posts]:
            break
        time.sleep(WAIT)
        posts = own_posts(handle)
    else:
        sys.exit(f"::error::Bluesky does not list the new post {options.expect}. Start this workflow again later.")

    new = [post for post in posts
           if post["record"]["createdAt"] >= state["since"] and post["uri"] not in state["copied"]]
    if options.dry_run:
        print(f"::notice::Dry run: Discord accepts the webhook \"{fetch('Discord', webhook)['name']}\"")
    for post in new:
        content = message(post, handle)
        print(content["content"], *(e["image"]["url"] for e in content["embeds"]), "-" * 20, sep="\n")
        if options.dry_run:
            continue
        fetch("Discord", webhook + "?wait=true", content)
        state["copied"].append(post["uri"])
        with open(options.state, "w", encoding="utf-8") as file:
            json.dump(state, file)
    print(f"::notice::{len(new)} posts {'would be sent' if options.dry_run else 'sent'} to Discord")


if __name__ == "__main__":
    main()
