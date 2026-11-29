// Regenerates the README screenshots in man/figures/ from a running STATS Studio.
// Usage: node shoot.js [--port 4321] [--out ../../man/figures] [--chrome /path/to/chrome]
// Edit the STEPS section when the UI flow changes.
const path = require('path');
const fs = require('fs');
const puppeteer = require('puppeteer-core');

const arg = (k, d) => { const i = process.argv.indexOf('--' + k); return i > 0 ? process.argv[i + 1] : d; };
const PORT = arg('port', '4321');
const OUT = path.resolve(arg('out', path.join(__dirname, '../../man/figures')));
const CHROME = arg('chrome', process.env.CHROME_PATH || [
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  '/usr/bin/google-chrome', '/usr/bin/chromium', '/usr/bin/chromium-browser',
  'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe'].find(fs.existsSync));
if (!CHROME) { console.error('Chrome not found; pass --chrome or set CHROME_PATH'); process.exit(1); }

const sleep = ms => new Promise(r => setTimeout(r, ms));

(async () => {
  fs.mkdirSync(OUT, { recursive: true });
  const b = await puppeteer.launch({ executablePath: CHROME, headless: 'new',
    defaultViewport: { width: 1400, height: 900, deviceScaleFactor: 2 } });
  const p = await b.newPage();
  await p.goto(`http://127.0.0.1:${PORT}`, { waitUntil: 'networkidle0' });

  const shot = async name => { await sleep(1500); await p.screenshot({ path: path.join(OUT, name + '.png') }); console.log('saved', name); };
  const nav = view => p.evaluate(v => Shiny.setInputValue('studio_nav', v, { priority: 'event' }), view);
  // Every wizard is in the DOM at once, so only act on the visible element.
  const vclick = async sel => {
    const ok = await p.evaluate(s => { const e = [...document.querySelectorAll(s)].find(e => e.offsetParent); if (!e) return false; e.click(); return true; }, sel);
    if (!ok) throw new Error('no visible element for ' + sel);
  };
  const assign = async (variable, role) => {
    await vclick(`.chip-list .chip[data-var="${variable}"]`); await sleep(200);
    await vclick(`.role-slot[data-role="${role}"]`); await sleep(300);
  };
  const next = async () => { await vclick('.wiz-next'); await sleep(1200); };

  // ==== STEPS (file names are referenced from README.md) ====
  await nav('new');
  await shot('08-new-project');
  await nav('datasets');
  await shot('09-data-library');
  await nav('new');

  await p.click('button[id$="sample_iris"]');
  await sleep(2800);                       // let the "Loaded sample" toast fade
  await shot('02-data-overview');

  await nav('hub');
  await shot('03-analysis-hub');

  await nav('wiz-regression'); await sleep(800);
  await assign('Petal.Length', 'response');
  await assign('Sepal.Length', 'predictors');
  await assign('Sepal.Width', 'predictors');
  await shot('04-wizard-variables');

  await next(); await next(); await next(); await sleep(1500);
  await shot('05-regression-results');

  await p.evaluate(() => { const t = [...document.querySelectorAll('.tab-btn')].filter(e => e.offsetParent); t[1] && t[1].click(); });
  await shot('06-regression-plot');

  await nav('project'); await sleep(800);
  await shot('07-project');

  await nav('landing'); await sleep(2500);   // autosave lists the project
  await shot('01-landing');

  await b.close();
})().catch(e => { console.error(e); process.exit(1); });
