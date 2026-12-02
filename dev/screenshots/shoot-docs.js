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
  // the images are light unless a scene says otherwise, whatever the OS theme is
  await p.emulateMediaFeatures([{ name: 'prefers-color-scheme', value: 'light' }]);

  // Wait until Shiny is idle, no output is redrawing and no toast is on screen.
  const settle = () => p.waitForFunction(() => !document.documentElement.classList.contains('shiny-busy') &&
    ![...document.querySelectorAll('.recalculating')].some(e => e.offsetParent) &&
    !document.querySelector('.toasts > *'), { timeout: 20000 });
  const shot = async (name, opts = {}) => {
    await sleep(opts.wait || 1500);
    await settle(); await sleep(300);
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
  // Set a select or text input by its input id.
  const setOpt = async (id, val) => {
    await p.evaluate((id, v) => {
      const el = document.getElementById(id); if (!el) throw new Error('no input ' + id);
      if (el.selectize) el.selectize.setValue(v);
      else { el.value = v; ['input', 'change'].forEach(n => el.dispatchEvent(new Event(n, { bubbles: true }))); }
    }, id, val);
    await sleep(900);
  };
  const fresh = async sample => {
    await p.goto(`http://127.0.0.1:${PORT}`, { waitUntil: 'networkidle0' });
    if (sample) { await nav('new'); await p.click(`button[id$="sample_${sample}"]`); await sleep(2800); }
  };

  // ==== SCENES (file names are referenced from vignettes/articles/*.Rmd) ====
  // One picture per feature. Add a scene only for a feature that has none.

  // --- Before any project exists ----------------------------------------
  await fresh();
  await nav('new');
  await shot('new-project');
  await nav('datasets');
  await shot('data-library');

  // --- A few other projects, so the home page shows several -------------
  const others = [
    ['mtcars', 'descriptives', [['mpg', 'vars'], ['hp', 'vars']]],
    ['PlantGrowth', 'anova', [['weight', 'response'], ['group', 'factors']]],
    ['ToothGrowth', 'tests', [['len', 'x'], ['supp', 'y']]]];
  for (const [sample, wizard, roles] of others) {
    await fresh(sample);
    await nav('wiz-' + wizard); await sleep(800);
    for (const [variable, role] of roles) await assign(variable, role);
    // the pictured test compares two groups; the default is a one-sample test
    if (wizard === 'tests') {
      await p.evaluate(() => { const e = document.getElementById('wiz_tests-opt_test');
        if (e.selectize) e.selectize.setValue('t2'); else { e.value = 't2'; e.dispatchEvent(new Event('change', { bubbles: true })); } });
      await sleep(300);
    }
    await next(); await next(); await next(); await sleep(1500);
    // two of these runs are also the article's results pictures
    if (wizard === 'anova') await shot('anova-3-results', { full: 2400 });
    if (wizard === 'tests') await shot('tests-3-results', { full: 2400 });
    await sleep(2500);                                   // autosave
  }

  // --- iris: analyses, project and home page ----------------------------
  await fresh('iris');
  await shot('overview-full', { full: 2400, wait: 300 });

  await nav('wiz-descriptives');
  await assign('Sepal.Length', 'vars'); await assign('Petal.Length', 'vars'); await assign('Petal.Width', 'vars');
  await assign('Species', 'group');
  await next(); await next(); await next(); await sleep(1200);
  await shot('descriptives-4-results', { full: 2400 });

  await nav('wiz-regression');
  await assign('Petal.Length', 'response');
  await assign('Sepal.Length', 'predictors'); await assign('Sepal.Width', 'predictors'); await assign('Species', 'predictors');
  await shot('regression-1-variables');
  await next(); await next(); await next(); await sleep(1500);
  await shot('regression-4-results', { full: 2400 });

  await nav('wiz-clustering');
  for (const v of ['Sepal.Length', 'Sepal.Width', 'Petal.Length', 'Petal.Width']) await assign(v, 'vars');
  await next(); await next(); await next(); await sleep(1500);
  await tab(1); await shot('clustering-4-scatter', { full: 1500 });

  await nav('project'); await sleep(800);
  await shot('project-full', { full: 1900 });

  await nav('landing'); await sleep(2500);               // autosave
  await shot('landing-light', { full: 1500 });
  await p.evaluate(() => { const d = [...document.querySelectorAll('details.export-menu')].find(e => e.offsetParent); d && d.setAttribute('open', ''); });
  await sleep(600);
  await shot('export-menu', { full: 1100 });

  // --- A fresh iris project: data pages, visualisation, report ----------
  await fresh('iris');
  await nav('overview');
  await tab(1);
  await p.evaluate(() => { const d = [...document.querySelectorAll('.prep-card details')].find(e => e.offsetParent); d.setAttribute('open', ''); });
  await sleep(600);
  await setOpt('overview-prep-c_left', 'Petal.Length');
  await setOpt('overview-prep-c_op', '/');
  await setOpt('overview-prep-c_right', 'Petal.Width');
  await setOpt('overview-prep-out', 'Petal.Ratio');
  await vclick('#overview-prep-add'); await sleep(1500);
  await shot('data-prepare', { full: 1500, wait: 4000 });
  await tab(2);
  await setOpt('overview-explore-x', 'Sepal.Length');
  await setOpt('overview-explore-y', 'Petal.Length');
  await shot('data-explore', { full: 1100 });

  await nav('wiz-visualisation');
  await assign('Sepal.Length', 'x'); await assign('Petal.Length', 'y'); await assign('Species', 'group');
  await next(); await next(); await next(); await sleep(1500);
  await tab(1); await shot('visualisation-3-plot', { full: 1500 });
  await nav('report'); await sleep(1500);
  await shot('report-preview', { wait: 3000 });

  await b.close();
})().catch(e => { console.error(e); process.exit(1); });
