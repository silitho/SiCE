// Tests "SiCE live" (SPEC WEB-05 to WEB-11) on the built website: node web/test-live.js [chromium firefox webkit]
// Needs Playwright and website/site built with --engine. The answers of lichess.org are made up here.
const http = require('http'), fs = require('fs'), path = require('path'), assert = require('assert');
const playwright = require('playwright');
const root = path.join(__dirname, '..', 'website', 'site');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.svg': 'image/svg+xml', '.wasm': 'application/wasm' };
const server = http.createServer((req, res) => {
  const file = path.join(root, new URL(req.url, 'http://x').pathname.replace(/^\/SiCE\//, '/'));
  if (!file.startsWith(root) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) return res.writeHead(404).end();
  res.writeHead(200, { 'content-type': types[path.extname(file)] || 'application/octet-stream' }).end(fs.readFileSync(file));
});

// Games: FEN (board and side) after each half move, clocks in seconds
const START = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w';
const material = { sans: 'e4 d5 exd5 Qxd5 Nc3 Qxg2 Bxg2', fens: [START,
  ['rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b', 'e2e4'], ['rnbqkbnr/ppp1pppp/8/3p4/4P3/8/PPPP1PPP/RNBQKBNR w', 'd7d5'],
  ['rnbqkbnr/ppp1pppp/8/3P4/8/8/PPPP1PPP/RNBQKBNR b', 'e4d5'], ['rnb1kbnr/ppp1pppp/8/3q4/8/8/PPPP1PPP/RNBQKBNR w', 'd8d5'],
  ['rnb1kbnr/ppp1pppp/8/3q4/8/2N5/PPPP1PPP/R1BQKBNR b', 'b1c3'], ['rnb1kbnr/ppp1pppp/8/8/8/2N5/PPPP1PqP/R1BQKBNR w', 'd5g2'],
  ['rnb1kbnr/ppp1pppp/8/8/8/2N5/PPPP1PBP/R1BQK1NR b', 'f1g2']] };
const mate = { sans: 'f3 e5 g4 Qh4#', fens: [START,
  ['rnbqkbnr/pppppppp/8/8/8/5P2/PPPPP1PP/RNBQKBNR b', 'f2f3'], ['rnbqkbnr/pppp1ppp/8/4p3/8/5P2/PPPPP1PP/RNBQKBNR w', 'e7e5'],
  ['rnbqkbnr/pppp1ppp/8/4p3/6P1/5P2/PPPPP2P/RNBQKBNR b', 'g2g4'], ['rnb1kbnr/pppp1ppp/8/4p3/6Pq/5P2/PPPPP2P/RNBQKBNR w', 'd8h4']] };
const user = (name, rating) => ({ user: { name }, rating });
const make = (g, more) => ({ id: 'abcd1234', speed: 'blitz', rated: true, clock: { initial: 300, increment: 3 },
  opening: { name: 'Test Opening' }, players: { white: user('Alice', 2500), black: user('Silitho', 2600) }, moves: g.sans, ...more });
// White's clock is 300 - 10 per own move, Black's 300 - 20
const stream = (g, players) => [{ id: 'abcd1234', players }, ...g.fens.map((f, i) => ({ fen: Array.isArray(f) ? f[0] : f,
  ...(i ? { lm: f[1] } : {}), wc: 300 - 10 * Math.ceil(i / 2), bc: 300 - 20 * Math.floor(i / 2) }))].map(l => JSON.stringify(l)).join('\n') + '\n';

async function check(name, base) {
  const browser = await playwright[name].launch(), errors = [], hosts = new Set();
  const open = async ({ game, fens, today = true, down = false, noEngine = false, lang = 'de/' }) => {
    const context = await browser.newContext({ viewport: { width: 1280, height: 900 } }), page = await context.newPage();
    page.on('pageerror', e => errors.push(e.message));
    page.on('request', r => hosts.add(new URL(r.url()).hostname));
    if (noEngine) await context.route('**/engine/worker.js*', r => r.abort());
    await context.route('https://lichess.org/**', route => {
      const url = route.request().url(), headers = { 'access-control-allow-origin': '*' };
      const json = body => route.fulfill({ headers, contentType: 'application/json', body: JSON.stringify(body) });
      if (down) return route.fulfill({ status: 500, headers });
      if (url.includes('/current-game')) return json(game);
      if (url.includes('/stream/game/')) return route.fulfill({ headers, contentType: 'application/x-ndjson', body: stream(fens, game.players) });
      if (url.endsWith('/activity')) {
        const now = Date.now();
        return json([{ interval: { start: now - 3600000, end: now + 3600000 },
          games: today ? { blitz: { win: 3, draw: 1, loss: 2 }, bullet: { win: 1, draw: 0, loss: 0 } } : {} }]);
      }
      return json({ perfs: { bullet: { rating: 2700, games: 10 }, blitz: { rating: 2650, games: 20 }, rapid: { rating: 1500, games: 0 } } });
    });
    await page.goto(base + lang + 'live.html');
    return page;
  };
  const wait = (page, f, arg) => page.waitForFunction(f, arg, { timeout: 60000 });
  const text = async (page, sel) => (await page.textContent(sel)).replace(/\s+/g, ' ').trim();
  const moves = page => page.locator('#moves button').allTextContents();
  const side = async (page, id) => ({ name: await text(page, `#${id} b`), info: await text(page, `#${id} span`),
    clock: await text(page, `#${id} time`), mark: await page.getAttribute(`#${id} i`, 'class'),
    taken: await page.locator(`#${id} span svg`).count(), lead: await page.locator(`#${id} span strong`).allTextContents() });
  const loaded = (page, n) => wait(page, n => document.querySelectorAll('#moves button').length === n, n);

  // WEB-05, 07, 08: a finished game, Silitho with Black
  let page = await open({ game: make(material, { status: 'resign', winner: 'black' }), fens: material });
  await loaded(page, 7);
  assert.equal(await text(page, '#state'), 'Letzte Partie: 0-1 (Aufgabe)');
  assert.deepEqual(await moves(page), material.sans.split(' '));
  assert.match(await text(page, '#info'), /5\+3 · gewertet · Test Opening$/);
  assert.equal(await page.locator('#lboard use').count(), 28, 'pieces on the board');
  let bottom = await side(page, 'bot'), top = await side(page, 'top');
  assert.equal(bottom.name, 'Silitho');
  assert.equal(top.name, 'Alice');
  assert.deepEqual([bottom.mark, top.mark], ['b', 'w']);
  assert.match(bottom.info, /^Schwarz · 2600/);
  assert.match(top.info, /^Weiß · 2500/);
  assert.deepEqual([top.taken, top.lead], [2, ['+8']], 'White took queen and pawn');
  assert.deepEqual([bottom.taken, bottom.lead], [2, []], 'Black took two pawns');
  assert.deepEqual([top.clock, bottom.clock], ['4:20', '4:00']);
  await page.click('#flip');
  assert.equal(await text(page, '#bot b'), 'Alice', 'flipped');
  assert.equal(await page.getAttribute('#bot i', 'class'), 'w');
  await page.click('#flip');
  // WEB-09
  assert.equal(await page.getAttribute('#bot b a', 'href'), 'https://lichess.org/@/Silitho');
  assert.equal(await page.getAttribute('#top b a', 'href'), 'https://lichess.org/@/Alice');
  await wait(page, () => !document.getElementById('sice').hidden);
  assert.equal(await text(page, '#ratings'), 'Bullet 2700 · Blitz 2650');
  assert.equal(await text(page, '#today'), 'Heute (UTC): 4 gewonnen, 1 remis, 2 verloren');
  // WEB-10: White has a queen for a pawn
  await wait(page, () => /^\+\d/.test(document.getElementById('score').textContent));
  assert.match(await text(page, '#score'), /Tiefe \d+$/);
  assert(await page.isVisible('#bar'));
  assert(await page.isVisible('#curve'));
  assert.match(await text(page, '#evbox label'), /nicht die Bewertung des Bots/);
  // WEB-06
  const disabled = async () => Promise.all(['first', 'prev', 'next', 'last'].map(id => page.isDisabled('#' + id)));
  assert.deepEqual(await disabled(), [false, false, true, true]);
  await page.click('#first');
  assert.deepEqual(await disabled(), [true, true, false, false]);
  assert.equal(await page.locator('#lboard use').count(), 32);
  assert.deepEqual([(await side(page, 'top')).taken, (await side(page, 'bot')).taken], [0, 0]);
  await page.keyboard.press('ArrowRight');
  await page.keyboard.press('ArrowRight');
  await page.keyboard.press('ArrowRight');
  assert.equal((await side(page, 'top')).taken, 1, 'after 2. exd5 White has taken a pawn');
  await page.keyboard.press('ArrowLeft');
  assert.equal((await side(page, 'top')).taken, 0);
  await page.locator('#moves button').nth(1).click();
  assert.equal(await page.getAttribute('#moves button[data-p="2"]', 'aria-current'), 'true');
  assert.deepEqual([(await side(page, 'top')).clock, (await side(page, 'bot')).clock], ['4:50', '4:40']);
  await page.click('#last');
  assert.deepEqual(await disabled(), [false, false, true, true]);
  await page.context().close();

  // WEB-10: the end of a game, and switched off
  page = await open({ game: make(mate, { status: 'mate', winner: 'black' }), fens: mate, today: false });
  await loaded(page, 4);
  assert.equal(await text(page, '#state'), 'Letzte Partie: 0-1 (Matt)');
  await wait(page, () => document.getElementById('score').textContent === '0-1');
  await wait(page, () => !document.getElementById('sice').hidden);
  assert.equal(await text(page, '#today'), 'Heute (UTC) noch keine beendete Partie.');
  await page.context().close();
  page = await open({ game: make(mate, { status: 'mate', winner: 'black' }), fens: mate });
  await page.uncheck('#think');
  await loaded(page, 4);
  await page.click('#first');
  await page.waitForTimeout(1500);
  assert.equal(await text(page, '#score'), '…', 'no calculation when switched off');
  await page.context().close();

  // WEB-05: a game in progress
  page = await open({ game: make(material, { status: 'started' }), fens: material, lang: '' });
  await loaded(page, 7);
  assert.equal(await text(page, '#state'), 'SiCE is playing now');
  // A move more arrives without a reload
  await page.context().close();
  const game = make(material, { status: 'started', moves: 'e4' }), fens = { fens: material.fens.slice(0, 2) };
  page = await open({ game, fens });
  await loaded(page, 1);
  game.moves = 'e4 d5';
  fens.fens = material.fens.slice(0, 3);
  await loaded(page, 2);
  assert.deepEqual(await moves(page), ['e4', 'd5']);
  await page.context().close();

  // WEB-11
  page = await open({ game: null, down: true });
  await wait(page, () => /nicht erreichbar/.test(document.getElementById('state').textContent));
  await page.context().close();
  page = await open({ game: make(material, { status: 'resign', winner: 'black' }), fens: material, noEngine: true });
  await loaded(page, 7);
  await page.waitForTimeout(1000);
  assert(await page.isHidden('#bar'));
  assert(await page.isHidden('#evbox'));
  assert.equal(await page.locator('#lboard use').count(), 28);
  await page.context().close();

  assert.deepEqual([...hosts].sort(), ['lichess.org', 'localhost'], 'no other hosts');
  assert.deepEqual(errors, []);
  await browser.close();
  console.log(`${name}: ok`);
}

server.listen(0, async () => {
  const names = process.argv.slice(2), base = `http://localhost:${server.address().port}/SiCE/`;
  try {
    for (const name of names.length ? names : ['chromium', 'firefox', 'webkit']) await check(name, base);
  } catch (e) { console.error(e); process.exitCode = 1; }
  server.close();
  process.exit();
});
