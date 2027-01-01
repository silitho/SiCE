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
  // Analysis (WEB-01 to WEB-04): the game moves on to 2 moves each, the analysis looks at it
  await move(page, 'd2', 'd4');
  const game = await text(page, 'moves'), lines = () => page.locator('#lines li').allTextContents();
  const searched = () => page.waitForFunction(() => /depth \d+$/.test(document.getElementById('info').textContent), null, { timeout: 60000 });
  const look = async selector => { await page.click(selector); await searched(); };
  await look('#analyse');
  assert.match(await text(page, 'status'), /^Evaluation [+-]?\d/);
  assert.match(await text(page, 'info'), /^After move 4 of 4 · White to move · depth \d+$/);
  let found = await lines();
  assert.equal(found.length, 3);
  for (const l of found) assert.match(l, /^[+-]?\d+\.\d\d3\. \S+/);
  assert(await page.isDisabled('#next'), 'nothing after the last move');
  for (const id of ['#hint', '#explain', '#undo', '#check']) assert(await page.isDisabled(id), id + ' rests in the analysis');
  await look('#prev');
  assert.match(await text(page, 'info'), /^After move 3 of 4 · Black to move/);
  for (const l of await lines()) assert.match(l, /2\.\.\. \S+/);
  await page.keyboard.press('ArrowLeft');
  await page.waitForFunction(() => /^After move 2 of 4 .*depth \d+$/.test(document.getElementById('info').textContent), null, { timeout: 60000 });
  await page.click('#first');
  await page.click('#next');
  await page.waitForFunction(() => /^After move 1 of 4 .*depth \d+$/.test(document.getElementById('info').textContent), null, { timeout: 60000 });
  // Positions of one's own
  const own = async fen => { await page.fill('#fen', fen); await page.click('#load button'); };
  await own('6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1');
  await searched();
  assert.match(await text(page, 'info'), /^Your position · White to move/);
  assert.equal(await text(page, 'status'), 'Evaluation +mate 1');
  assert.equal((await lines())[0], '+mate 11. Ra8#');
  await own('q5k1/8/8/8/8/8/8/6K1 b - - 0 1');
  await searched();
  assert.match(await text(page, 'status'), /^Evaluation -/, 'scores are from White\'s side');
  await own('not a position');
  await page.waitForFunction(() => document.getElementById('fenerror').textContent !== '');
  assert.equal(await text(page, 'fenerror'), 'That is not a valid position.');
  assert.match(await text(page, 'info'), /^Your position · Black to move/, 'the position before stays');
  for (const [fen, status] of [['7k/5Q2/6K1/8/8/8/8/8 b - - 0 1', 'Stalemate. Draw.'], ['R5k1/5ppp/8/8/8/8/5PPP/6K1 b - - 0 1', 'Checkmate. White wins.']]) {
    await own(fen);
    await page.waitForFunction(status => document.getElementById('status').textContent === status, status);
    assert.equal((await lines()).length, 0);
  }
  await act(page, '#analyse');
  await page.waitForFunction(() => !document.getElementById('hint').disabled, null, { timeout: 60000 });
  assert.equal(await text(page, 'moves'), game, 'the game is as before');
  assert.equal(await text(page, 'status'), 'Your move.');
  assert(await page.isHidden('#analysis'));
  await act(page, '#undo');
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
  // The finished game can be analysed, and a new game ends the analysis
  await page.click('#analyse');
  await page.waitForFunction(() => document.getElementById('status').textContent === 'Matt. Schwarz hat gewonnen.');
  await page.click('#prev');
  await page.waitForFunction(() => /Tiefe \d+$/.test(document.getElementById('info').textContent), null, { timeout: 60000 });
  assert.match((await page.locator('#lines li').first().textContent()), /^-Matt 12\.\.\. Qh4#$/);
  assert.equal(await page.evaluate(() => document.documentElement.scrollWidth), 360, 'analysis too wide');
  await act(page, '#new');
  assert(await page.isHidden('#analysis'));
  await page.evaluate(() => localStorage.setItem('sice-play-1', JSON.stringify(
    { moves: ['f2f3', 'e7e5', 'g2g4', 'd8h4'], sans: ['f3', 'e5', 'g4', 'Qh4#'], me: 'w', opponent: '', level: '', time: '1000' })));
  await page.reload();
  await idle(page);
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
  // Resigning and the record (WEB-12, WEB-13), in a browser of its own
  const fresh = await open('play.html', { viewport: { width: 360, height: 740 } });
  const record = () => fresh.locator('#score tbody tr').evaluateAll(rows => rows.map(r => [...r.cells].map(c => c.textContent).join(' ')));
  const resign = () => fresh.click('#resign');
  const asking = async () => await fresh.textContent('#resign') === 'Really resign?';
  assert.equal(await text(fresh, 'noscore'), 'No finished game yet.');
  assert(await fresh.isHidden('#score'));
  assert(await fresh.isDisabled('#resign'), 'nothing to resign before the first move');
  await fresh.selectOption('#opponent', 'Tal');
  await move(fresh, 'e2', 'e4');
  await fresh.dblclick('#resign');
  assert(await asking(), 'a double click only asks');
  await fresh.click('h1');
  assert(!await asking(), 'anything else takes the question back');
  await resign();
  assert(await asking());
  assert.equal(await text(fresh, 'status'), 'Your move.');
  await resign();
  assert.equal(await text(fresh, 'status'), 'You resigned. SiCE wins.');
  assert.deepEqual(await record(), ['Tal 0 0 1']);
  assert(await fresh.isHidden('#noscore'));
  await fresh.reload();
  await idle(fresh);
  assert.equal(await text(fresh, 'status'), 'You resigned. SiCE wins.', 'resigned after a reload');
  assert.deepEqual(await record(), ['Tal 0 0 1'], 'counted once');
  for (const id of ['#resign', '#undo', '#hint']) assert(await fresh.isDisabled(id), id + ' rests after resigning');
  for (const id of ['#explain', '#check', '#analyse']) assert(!await fresh.isDisabled(id), id + ' still works');
  await fresh.click('[data-sq=d2]');
  assert.equal(await fresh.locator('#squares .sel').count(), 0, 'no more moves');
  assert.equal(await fresh.evaluate(() => document.documentElement.scrollWidth), 360, 'record too wide');
  // A game given up with "New game" does not count, nor does one with two opponents
  await act(fresh, '#new');
  await move(fresh, 'e2', 'e4');
  await act(fresh, '#new');
  await move(fresh, 'e2', 'e4');
  await fresh.selectOption('#opponent', 'Karpov');
  await move(fresh, 'd2', 'd4');
  await resign();
  await resign();
  assert.equal(await text(fresh, 'status'), 'You resigned. SiCE wins.');
  assert.deepEqual(await record(), ['Tal 0 0 1']);
  // A game that ends by itself counts once, also after take back and another end
  await fresh.evaluate(() => localStorage.setItem('sice-play-1', JSON.stringify(
    { moves: ['f2f3', 'e7e5'], sans: ['f3', 'e5'], me: 'w', opponent: '', level: '', time: '1000' })));
  await fresh.reload();
  await idle(fresh);
  await move(fresh, 'g2', 'g4');
  assert.equal(await text(fresh, 'status'), 'Checkmate. SiCE wins.');
  assert.deepEqual(await record(), ['SiCE 0 0 1', 'Tal 0 0 1']);
  await fresh.reload();
  await idle(fresh);
  await act(fresh, '#undo');
  await move(fresh, 'g2', 'g4');
  assert.equal(await text(fresh, 'status'), 'Checkmate. SiCE wins.');
  assert.deepEqual(await record(), ['SiCE 0 0 1', 'Tal 0 0 1']);

  assert.deepEqual(errors, []);
  if (process.env.SHOTS) await fresh.screenshot({ path: path.join(process.env.SHOTS, name + '-record.png'), fullPage: true });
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
