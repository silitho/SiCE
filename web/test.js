// Plays on the built website: node web/test.js [chromium firefox webkit]
// Needs Playwright and website/site built with --engine. Fails if a step does not work.
const http = require('http'), fs = require('fs'), path = require('path'), assert = require('assert');
const playwright = require('playwright');
const root = path.join(__dirname, '..', 'website', 'site');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.svg': 'image/svg+xml', '.wasm': 'application/wasm' };
// Like GitHub Pages under /SiCE/ and without the headers COOP and COEP.
const server = http.createServer((req, res) => {
  const file = path.join(root, new URL(req.url, 'http://x').pathname.replace(/^\/SiCE\//, '/'));
  if (!file.startsWith(root) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) return res.writeHead(404).end();
  res.writeHead(200, { 'content-type': types[path.extname(file)] || 'application/octet-stream' }).end(fs.readFileSync(file));
});

async function check(name, base) {
  const browser = await playwright[name].launch(), errors = [];
  const open = async (url, options) => {
    const page = await (await browser.newContext(options)).newPage();
    page.on('pageerror', e => errors.push(e.message));
    await page.goto(base + url);
    await idle(page);
    return page;
  };
  const idle = page => page.waitForFunction(() => !document.getElementById('new').disabled, null, { timeout: 60000 });
  const text = (page, id) => page.textContent('#' + id);
  const act = async (page, selector) => { await page.click(selector); await idle(page); };
  const move = async (page, from, to) => { await page.click(`[data-sq=${from}]`); await act(page, `[data-sq=${to}]`); };

  let page = await open('play.html', { viewport: { width: 1280, height: 800 } });
  assert(await page.locator('#opponent option').count() > 35, 'opponents');
  await page.selectOption('#opponent', 'Tal');
  await page.selectOption('#level', '');
  await move(page, 'e2', 'e4');
  assert.match(await text(page, 'moves'), /^1\. e4 \S+$/);
  assert.match(await text(page, 'info'), /depth \d+/);
  const speed = await text(page, 'info');
  await act(page, '#explain');
  assert.match(await text(page, 'words'), /better|equal|winning/);
  await act(page, '#check');
  assert.match(await text(page, 'words'), /e4/);
  // Hints in three stages, all from one search
  const hint = async page => { await act(page, '#hint'); return page.locator('#words p').allTextContents(); };
  assert.match((await hint(page)).join('|'), /^Theme: [^|]+$/);
  assert.match((await hint(page)).join('|'), /^Theme: [^|]+\|Piece: \w+ on \w\d$/);
  const hints = await hint(page);
  assert.match(hints.join('|'), /\|Piece: \w+ on (\w\d)\|Hint: \S+ \(\1\w+/);
  await act(page, '#explain');
  assert.deepEqual(await hint(page), hints, 'the same hints again');
  await page.dragAndDrop('[data-sq=g1]', '[data-sq=f3]');
  await idle(page);
  assert.match(await text(page, 'moves'), /2\. Nf3 \S+$/);
  await page.reload();
  await idle(page);
  assert.match(await text(page, 'moves'), /2\. Nf3 \S+$/, 'game kept after a reload');
  assert.equal(await page.inputValue('#opponent'), 'Tal');
  await act(page, '#undo');
  assert.match(await text(page, 'moves'), /^1\. e4 \S+$/);
  assert.match((await hint(page)).join('|'), /^Theme: [^|]+$/, 'first stage in a new position');
  // Changed settings are kept without a move
  const settings = { opponent: 'Karpov', level: '2000', colour: 'b', time: '300' };
  for (const [id, value] of Object.entries(settings)) await page.selectOption('#' + id, value);
  await page.reload();
  await idle(page);
  for (const [id, value] of Object.entries(settings)) assert.equal(await page.inputValue('#' + id), value, id + ' kept after a reload');
  assert.match(await text(page, 'moves'), /^1\. e4 \S+$/, 'the game goes on');
  await act(page, '#new');
  assert.match(await text(page, 'moves'), /^1\. \S+$/, 'SiCE begins');

  // German page on a phone, a game that ends: 1.f3 e5 2.g4 Qh4#
  page = await open('de/play.html', { viewport: { width: 360, height: 740 } });
  assert.equal(await page.evaluate(() => document.documentElement.scrollWidth), 360, 'page too wide');
  await page.evaluate(() => localStorage.setItem('sice-play-1', JSON.stringify(
    { moves: ['f2f3', 'e7e5'], sans: ['f3', 'e5'], me: 'w', opponent: '', level: '', time: '1000' })));
  await page.reload();
  await idle(page);
  await move(page, 'g2', 'g4');
  assert.equal(await text(page, 'status'), 'Matt. SiCE hat gewonnen.');
  assert(await page.isDisabled('#hint'), 'no hint after the end');
  // Stalemate is named, a draw with moves left is only a draw
  const load = async moves => {
    await page.evaluate(moves => localStorage.setItem('sice-play-1', JSON.stringify(
      { moves, sans: moves, me: 'w', opponent: '', level: '', time: '300' })), moves.split(' '));
    await page.reload();
    await idle(page);
  };
  await load('e2e3 a7a5 d1h5 a8a6 h5a5 h7h5 h2h4 a6h6 a5c7 f7f6 c7d7 e8f7 d7b7 d8d3 b7b8 d3h7 b8c8 f7g6 c8e6');
  assert.equal(await text(page, 'status'), 'Patt. Remis.');
  await load('g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1 f6g8');
  assert.equal(await text(page, 'status'), 'Remis.');
  // Promotion with a choice of pieces
  const line = 'a2a4 b7b5 a4b5 a7a6 b5a6 h7h6 a6a7 h6h5'.split(' ');
  await page.evaluate(moves => localStorage.setItem('sice-play-1', JSON.stringify(
    { moves, sans: moves, me: 'w', opponent: '', level: '800', time: '300' })), line);
  await page.reload();
  await idle(page);
  // Full strength and in German although the opponent plays at level 800
  await hint(page);
  await hint(page);
  const german = (await hint(page)).join('|'), depth = /^Thema: .+\|Figur: Bauer auf a7\|Tipp: axb8=Q\S* .*Tiefe (\d+)/.exec(german);
  assert(depth && depth[1] >= 10, german);
  await act(page, '#explain');
  assert.match(await text(page, 'words'), /Weiß/);
  await page.click('[data-sq=a7]');
  await page.click('[data-sq=b8]');
  await act(page, '#promo button:last-child');
  assert.match(await text(page, 'moves'), /axb8=N/);
  assert.deepEqual(errors, []);
  if (process.env.SHOTS) await page.screenshot({ path: path.join(process.env.SHOTS, name + '.png'), fullPage: true });
  await browser.close();
  console.log(`${name}: ok (${speed})`);
}

server.listen(0, async () => {
  const names = process.argv.slice(2), base = `http://localhost:${server.address().port}/SiCE/`;
  try {
    for (const name of names.length ? names : ['chromium', 'firefox', 'webkit']) await check(name, base);
  } catch (e) { console.error(e); process.exitCode = 1; }
  server.close();
  process.exit();
});
