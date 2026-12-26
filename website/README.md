# SiCE website

The source of <https://silitho.github.io/SiCE/>. `.github/workflows/pages.yml` builds and publishes
it when a change to this folder, `help.md` or the version number reaches `main`.

Try it locally (needs the Python package `markdown`):

```
python3 website/build.py
python3 website/check_links.py
```

The result is in `website/site/`, English at the root and German in `de/`.

- **Text:** `src/*.html`. `[[Deutsch||English]]` holds both languages, `{{name}}` is filled in by `build.py`.
- **News:** add `src/news/YYYY-MM-DD.md` (a second post on a day: `YYYY-MM-DD-topic.md`), German first, then `---`, then English.
- **Documentation page:** comes from `help.md`, the German one from `help_de.md`. Change both together: the
  build stops when their headings no longer match, and nobody else checks that they say the same. `GROUPS` in `helpdoc.py` sets the order; new sections go to the end until they are listed there.
- **Opponent profiles:** `profiles.py` holds the texts and numbers in both languages. `build.py` puts them into
  the documentation page after "Personality profiles" (which is why there is a German docs page), `wiki.py` makes
  one wiki page per language from them. The article `src/opponents.html` shows the same texts; a news post
  links to it, the menu does not.
- **Screenshots:** `src/img/`, listed in `build.py` under `shots`. They are our own captures of SiCE running in each app.
- **Feed:** `build.py` writes the news to `feed.xml` and `de/feed.xml`.
- **Share image:** `src/img/share-en.png` and `share-de.png` appear when someone shares a link. `node website/share.js` makes them from the built home page (needs Playwright).
- **Play page:** `play.html`, `play.js` and `play.css`. The engine comes from [`web/`](../web/README.md); without `--engine` the page is built but nobody can play on it.
- **Live page:** `live.html`, `live.js` and `live.css`. The visitor’s browser reads the current game of the Lichess bot from the public Lichess API; no key, nothing is stored. The evaluation bar and curve come from the same engine as the play page, running in the visitor’s browser.
- **Release:** the download buttons use the latest GitHub release.

## Wiki

The [wiki](https://github.com/silitho/SiCE/wiki) shows `help.md` and `help_de.md` as well, one page per section
and language, in the same order. `wiki.py` builds the pages and `.github/workflows/wiki.yml` publishes them when
one of the two files changes on `main`. Do not edit or rename these pages in the wiki: every change there starts the
workflow, which restores them. The texts of the two home pages are `HOME` and
`STARTSEITE` in `wiki.py`. English is the default: the sidebar is English and links the German translation, and
every page links to its translation. Pages you add yourself stay.
