// Make the share images website/src/img/share-*.png from the built home page. Needs Playwright.
const { chromium } = require('playwright');
const path = require('path');
const text = {
  en: 'A chess opponent with a style of its own that tells you why',
  de: 'Ein Schachgegner mit eigenem Stil, der dir erklärt, warum',
};

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1200, height: 630 }, colorScheme: 'light' });
  for (const [lang, claim] of Object.entries(text)) {
    await page.goto('file://' + path.join(__dirname, 'site', 'index.html'));
    await page.evaluate(claim => {
      const board = document.getElementById('board').outerHTML, logo = document.querySelector('.logo svg').outerHTML;
      document.body.innerHTML = `<div class="dark" style="width:1200px;height:630px;display:grid;grid-template-columns:1fr 510px;gap:56px;align-items:center;padding:60px">
        <div><div id="mark" style="display:flex;align-items:center;gap:24px;font-size:76px;font-weight:800">${logo}SiCE</div>
        <p style="font-size:46px;line-height:1.2;font-weight:700;margin-top:44px;text-wrap:balance">${claim}</p>
        <p style="font-size:26px;margin-top:36px;color:#f4a825">silitho.github.io/SiCE</p></div>${board}</div>`;
      document.querySelector('#mark svg').style.cssText = 'width:104px;height:104px';
    }, claim);
    await page.screenshot({ path: path.join(__dirname, 'src', 'img', `share-${lang}.png`) });
  }
  await browser.close();
})();
