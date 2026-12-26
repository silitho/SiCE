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
    const page = await (await browser.newContext({ viewport: { width: 1200, height: 900 } })).newPage();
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
