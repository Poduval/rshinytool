// Regenerates the detailed screenshots used by the pkgdown articles
// (vignettes/articles/images/). The README set (man/figures) comes from shoot.js.
// Usage: node shoot-docs.js [--port 4321] [--out ../../vignettes/articles/images] [--chrome /path]
// Needs a running STATS Studio on --port. Edit the SCENES section when the UI flow changes.
const path = require('path');
const fs = require('fs');
const puppeteer = require('puppeteer-core');

const arg = (k, d) => { const i = process.argv.indexOf('--' + k); return i > 0 ? process.argv[i + 1] : d; };
const PORT = arg('port', '4321');
const OUT = path.resolve(arg('out', path.join(__dirname, '../../vignettes/articles/images')));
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

  const shot = async (name, opts = {}) => {
    await sleep(opts.wait || 1500);
    const file = path.join(OUT, name + '.png');
    if (opts.full) {
      // tall page: hide the sticky wizard footer, cap the height
      await p.addStyleTag({ content: '.wiz-foot{display:none !important}' }).then(h => h.evaluate(e => { window.__ft = e; }));
      const h = await p.evaluate(() => document.documentElement.scrollHeight);
      await p.screenshot({ path: file, captureBeyondViewport: true, clip: { x: 0, y: 0, width: 1400, height: Math.min(h, opts.full) } });
      await p.evaluate(() => window.__ft && window.__ft.remove());
    } else await p.screenshot({ path: file, ...opts.shot });
    console.log('saved', name);
  };
  const nav = async view => { await p.evaluate(v => Shiny.setInputValue('studio_nav', v, { priority: 'event' }), view); await sleep(900); };
  // Every wizard is in the DOM at once, so only act on visible elements.
  const vclick = async sel => {
    const ok = await p.evaluate(s => { const e = [...document.querySelectorAll(s)].find(e => e.offsetParent); if (!e) return false; e.click(); return true; }, sel);
    if (!ok) throw new Error('no visible element for ' + sel);
  };
  const assign = async (variable, role) => {
    await vclick(`.chip-list .chip[data-var="${variable}"]`); await sleep(200);
    await vclick(`.role-slot[data-role="${role}"]`); await sleep(300);
  };
  const next = async () => { await vclick('.wiz-next'); await sleep(1200); };
  const tab = async i => { await p.evaluate(n => { const t = [...document.querySelectorAll('.tab-btn')].filter(e => e.offsetParent); t[n] && t[n].click(); }, i); await sleep(700); };
  // Set a wizard option: wiz = 'tests', name = 'test', val = 't2' (select), a number, or true/false (checkbox).
  const setOpt = async (wiz, name, val) => {
    await p.evaluate((id, v) => {
      const el = document.getElementById(id); if (!el) throw new Error('no input ' + id);
      if (el.selectize) el.selectize.setValue(v);
      else if (el.type === 'checkbox') { if (el.checked !== v) el.click(); }
      else if (el.type === 'radio') { document.querySelector(`input[name="${el.name}"][value="${v}"]`).click(); }
      else { el.value = v; el.dispatchEvent(new Event('input', { bubbles: true })); el.dispatchEvent(new Event('change', { bubbles: true })); }
    }, `wiz_${wiz}-opt_${name}`, val);
    await sleep(300);
  };
  const fresh = async sample => {
    await p.goto(`http://127.0.0.1:${PORT}`, { waitUntil: 'networkidle0' });
    if (sample) { await nav('new'); await p.click(`button[id$="sample_${sample}"]`); await sleep(2800); }
  };
  const theme = t => p.evaluate(t => document.documentElement.setAttribute('data-theme', t), t);

  // ==== SCENES (file names are referenced from vignettes/articles/*.Rmd) ====

  // --- Session A: iris -------------------------------------------------
  await fresh();
  await nav('new');
  await shot('new-project');
  await nav('datasets');
  await shot('data-library');
  await nav('new');
  await p.click('button[id$="sample_iris"]'); await sleep(2800);
  await shot('overview-top');
  await shot('overview-full', { full: 2400, wait: 300 });

  await nav('hub');
  await shot('hub');

  // Descriptives
  await nav('wiz-descriptives');
  await assign('Sepal.Length', 'vars'); await assign('Petal.Length', 'vars'); await assign('Petal.Width', 'vars');
  await assign('Species', 'group');
  await shot('descriptives-1-variables');
  await next(); await shot('descriptives-2-options');
  await next(); await shot('descriptives-3-plot-options');
  await next(); await sleep(1200);
  await shot('descriptives-4-results', { full: 2400 });
  await tab(1); await shot('descriptives-5-plot', { full: 1500 });

  // Regression (all four steps)
  await nav('wiz-regression');
  await assign('Petal.Length', 'response');
  await assign('Sepal.Length', 'predictors'); await assign('Sepal.Width', 'predictors'); await assign('Species', 'predictors');
  await shot('regression-1-variables');
  await next(); await shot('regression-2-options');
  await next(); await shot('regression-3-plot-options');
  await next(); await sleep(1500);
  await shot('regression-4-results', { full: 2400 });
  await tab(1); await shot('regression-5-plot-fit', { full: 1500 });
  await tab(2); await shot('regression-6-plot-diagnostics', { full: 1500 });

  // Correlation (regression wizard without a response)
  await nav('hub'); await nav('wiz-regression');
  await p.evaluate(() => { const r = [...document.querySelectorAll('.role-slot[data-role="response"]')].find(e => e.offsetParent); const x = r && r.querySelector('.slot-clear, .chip-remove, button'); x && x.click(); });
  await sleep(300);

  // Clustering
  await nav('wiz-clustering');
  for (const v of ['Sepal.Length', 'Sepal.Width', 'Petal.Length', 'Petal.Width']) await assign(v, 'vars');
  await shot('clustering-1-variables');
  await next(); await shot('clustering-2-options');
  await next(); await next(); await sleep(1500);
  await shot('clustering-3-results', { full: 1700 });
  await tab(1); await shot('clustering-4-scatter', { full: 1500 });
  await tab(2); await shot('clustering-5-elbow', { full: 1500 });

  // Project: add a note, a filter, open the Export menu
  await nav('project'); await sleep(800);
  await shot('project-full', { full: 1900 });
  await p.evaluate(() => { const d = [...document.querySelectorAll('details.filter-form')].find(e => e.offsetParent); d && d.setAttribute('open', ''); });
  await sleep(600);
  await shot('project-filter-form');
  await sleep(600);
  await p.evaluate(() => document.querySelectorAll('details[open]').forEach(d => d.removeAttribute('open')));
  await theme('dark'); await shot('project-dark', { wait: 600 }); await theme('light');

  // Home page with the project card (autosave runs ~1.5 s after the last edit)
  await nav('landing'); await sleep(2500);
  await shot('landing-light', { full: 1800 });
  await p.evaluate(() => { const d = [...document.querySelectorAll('details.export-menu')].find(e => e.offsetParent); d && d.setAttribute('open', ''); });
  await sleep(600);
  await shot('export-menu', { full: 900 });
  await p.evaluate(() => document.querySelectorAll('details[open]').forEach(d => d.removeAttribute('open')));
  await theme('dark'); await shot('landing-dark', { wait: 600, full: 1800 }); await theme('light');

  // --- Session B: ToothGrowth (two-group tests) --------------------------
  await fresh('ToothGrowth');
  await nav('wiz-tests');
  await assign('len', 'x'); await assign('supp', 'y');
  await shot('tests-1-variables');
  await setOpt('tests', 'test', 't2');
  await next(); await shot('tests-2-options');
  await next(); await next(); await sleep(1500);
  await shot('tests-3-results', { full: 2400 });
  await tab(1); await shot('tests-4-plot', { full: 1500 });
  // The Q-Q plot exists for one-sample and paired tests only, so use a one-sample t-test.
  await fresh('ToothGrowth');
  await nav('wiz-tests');
  await assign('len', 'x');
  await next(); await next(); await next(); await sleep(1500);
  await tab(2); await shot('tests-5-qq', { full: 1500 });

  // --- Session C: PlantGrowth (ANOVA) ------------------------------------
  await fresh('PlantGrowth');
  await nav('wiz-anova');
  await assign('weight', 'response'); await assign('group', 'factors');
  await shot('anova-1-variables');
  await next(); await shot('anova-2-options');
  await next(); await next(); await sleep(1500);
  await shot('anova-3-results', { full: 2400 });
  await tab(1); await shot('anova-4-plot', { full: 1500 });
  await tab(2); await shot('anova-5-plot', { full: 1500 });

  // --- Session D: mtcars (a second look at the data overview) ------------
  await fresh('mtcars');
  await shot('overview-mtcars', { full: 2400 });

  await b.close();
})().catch(e => { console.error(e); process.exit(1); });
