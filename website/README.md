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
- **News:** add `src/news/YYYY-MM-DD.md`, German first, then `---`, then English.
- **Documentation page:** comes from `help.md`. `GROUPS` in `build.py` sets the order; new sections go to the end until they are listed there.
- **Screenshots:** `src/img/`, listed in `build.py` under `shots`. They are our own captures of SiCE running in each app.
- **Release:** the download buttons use the latest GitHub release.
