# SiCE in the browser (trial, ME-385)

- `build.sh [folder]`: builds SiCE as WebAssembly with Emscripten (`emcc` in the PATH). Result: `sice.js`
- `page.py <folder> <output.html>`: puts the engine and `page.html` into one HTML file that also opens from disk
- `web.cpp`: replaces `src/main.cpp`; `worker.js` runs it in a Web Worker

One thread, because threads in the browser need the headers COOP and COEP, which GitHub Pages does not
send. The bitbases are off: they are computed in a background thread. The page is not part of the website.
