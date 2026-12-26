# SiCE in the browser

The engine of the page [Play against SiCE](https://silitho.github.io/SiCE/play.html), built as
WebAssembly. The page itself is `website/src/play.html` with `play.js` and `play.css`.

- `build.sh [folder]` needs [Emscripten](https://emscripten.org) (`emcc` in the `PATH`) and writes
  `worker.js`, `sice.js` and `sice.wasm`, by default to `build-web/`
- `web.cpp` takes the place of `src/main.cpp`
- `worker.js` runs the engine in a Web Worker, so that the page stays responsive
- `test.js` plays on the built website in Chromium, Firefox and WebKit (needs Playwright)
- `test-live.js` tests the live page (SPEC WEB-05 to WEB-11) with made-up answers of Lichess

Try it locally:

```
web/build.sh
python3 website/build.py --engine build-web
python3 -m http.server --directory website/site
```

Limits: one thread, because threads need the headers COOP and COEP, which GitHub Pages does not send.
The bitbases are off, because they are computed in a second thread.
