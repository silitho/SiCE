// SPEC WATCH-11: the spectator page in the browser, on the made-up test folder of watch_page_test.py.
const { spawn } = require('child_process');
const { chromium } = require('playwright');
const [helper, project, work] = process.argv.slice(2);
// Everything that is specific to this project's page
const TITLE = 'Good change', OFFLINE = /Keine Verbindung/;

const check = (name, ok, detail = '') => console.log(ok ? `PASS ${name}` : `FAIL ${name} | ${String(detail).slice(0, 200)}`);

(async () => {
  const server = spawn('python3', ['-B', helper, project, work, '--serve'], { stdio: ['pipe', 'pipe', 'inherit'] });
  const base = await new Promise(done => server.stdout.once('data', d => done(String(d).trim())));
  const browser = await chromium.launch(), errors = [], hosts = new Set();
  try {
    const page = await (await browser.newContext({ viewport: { width: 1200, height: 900 }, locale: 'de-DE' })).newPage();
    page.on('pageerror', e => errors.push(e.message));
    page.on('request', r => hosts.add(new URL(r.url()).hostname));
    await page.goto(base);
    const run = page.locator('#runs article', { hasText: TITLE });
    await run.waitFor({ timeout: 20000 });
    check('WATCH-11 match with title and number of games', /Partien\s*4/.test(await run.textContent()), await run.textContent());
    check('WATCH-11 warning of a time forfeit', await page.locator('#runs [role=alert]').count() > 0);
    check('WATCH-11 queue', await page.locator('#queue li', { hasText: 'By hand' }).count() === 1);
    await run.getByRole('button', { name: /beendete Partie/ }).click();
    await page.waitForFunction(() => document.querySelectorAll('#rmoves li, #rmoves button').length > 0, null, { timeout: 20000 });
    check('WATCH-11 replay', await page.locator('#rboard use').count() === 32, await page.locator('#rboard use').count());
    await page.click('#first');
    check('WATCH-11 back to the start', /Anfangsstellung/.test(await page.textContent('#rinfo')));
    await page.click('#bigopen');
    check('WATCH-11 big screen opens', await page.isVisible('#big'));
    await page.click('#bigclose');
    check('WATCH-11 big screen closes', await page.isHidden('#big'));
    check('WATCH-01 the page asks only its own server', [...hosts].join() === '127.0.0.1', [...hosts]);
    check('WATCH-11 no script errors', errors.length === 0, errors);
    const english = await (await browser.newContext({ viewport: { width: 1200, height: 900 }, locale: 'en-US' })).newPage();
    english.on('pageerror', e => errors.push(e.message));
    await english.goto(base);
    const changed = english.locator('#runs article', { hasText: TITLE });
    await changed.waitFor({ timeout: 20000 });
    await changed.getByRole('button', { name: /finished game/ }).click();
    await english.waitForFunction(() => document.querySelectorAll('#rmoves li, #rmoves button').length > 0, null, { timeout: 20000 });
    const text = await english.innerText('body');
    check('WATCH-16 English for an English browser', /Test games/.test(text) && /Games\s*4/.test(text) && /Queue/.test(text), text);
    const left = text.match(/Testpartien|Warteschlange|Partie\b|Partien|Weiß|Schwarz|Bedenkzeit|Eröffnung|Lade …/g);
    check('WATCH-16 no German left', !left, left);
    await english.click('#lang');
    await english.locator('#runs article', { hasText: TITLE }).waitFor({ timeout: 20000 });
    check('WATCH-16 button switches to German', /Testpartien/.test(await english.innerText('body')));
    await english.goto(base);
    await english.locator('#runs article', { hasText: TITLE }).waitFor({ timeout: 20000 });
    check('WATCH-16 choice is kept', /Testpartien/.test(await english.innerText('body')) && errors.length === 0, errors);
    const raised = await page.evaluate(() => [...document.querySelectorAll('button')].filter(b => /outset|inset/.test(getComputedStyle(b).borderTopStyle)).map(b => b.id || b.textContent));
    check('WATCH-11 no button with the raised border of the browser', raised.length === 0, raised);
    // made-up figures, so that the boards of the opening balance are there
    const balance = await (await browser.newContext({ viewport: { width: 1200, height: 900 }, locale: 'de-DE' })).newPage();
    const row = { name: 'Position', fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1', games: 4, white: 0, draws: 4, black: 0 };
    await balance.route('**/api/state*', async route => {
      const answer = await route.fetch(), state = await answer.json();
      state.balance = { games: 48, positions: 12, often: 12, enough: 4, drawish: Array(8).fill(row), onesided: Array(4).fill(row), families: [] };
      await route.fulfill({ response: answer, json: state });
    });
    await balance.goto(base);
    await balance.locator('#balance svg.board').nth(11).waitFor({ timeout: 20000 });
    const widths = await balance.locator('#balance svg.board').evaluateAll(list => list.map(b => Math.round(b.getBoundingClientRect().width)));
    check('WATCH-11 small boards in the opening balance', widths.every(w => w >= 140 && w <= 220), widths);
    if (process.env.SHOT) await balance.locator('#balancesec').screenshot({ path: process.env.SHOT });
    await balance.close();
    server.stdin.end();
    await page.locator('#offline').waitFor({ state: 'visible', timeout: 20000 });
    check('WATCH-11 server gone is reported', OFFLINE.test(await page.textContent('#offline')));
  } catch (e) {
    check('WATCH-11 browser test', false, e.message);
  } finally {
    await browser.close();
    server.kill();
  }
})();
