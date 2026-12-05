// Phase 5 step 5.2: screenshots of the game at several frame sizes. Usage: node tests/web/frame_shots.js <outdir> [query]
// With ELYSE_RELEASE_CODE set (read from the environment, never printed) it also shoots lesson 2.7 in projection mode with the
// case open, for the Lab Report and rule-out grid; without it that set is skipped. The file names carry no query, so no code leaks.
const { chromium } = require('playwright');
const port = process.env.PORT || '8841';
const out = process.argv[2] || 'shots/frames';
const SETS = [['', process.argv[3] || 'lesson=sandbox']];
if (process.env.ELYSE_RELEASE_CODE && !process.argv[3]) { SETS.push(['2_7_', 'lesson=2_7&mode=projection&release=' + encodeURIComponent(process.env.ELYSE_RELEASE_CODE)]); } else if (!process.argv[3]) { console.log('NOTE ELYSE_RELEASE_CODE not set: the open Lab Report set (lesson 2.7) is skipped'); }
const SIZES = [[1180, 500, 1], [900, 500, 1], [700, 420, 1], [560, 360, 1], [360, 640, 2], [1180, 500, 1.5]];
// Same formula as FrameFit.view_scale (scripts/ui/frame_fit.gd). Tab centres and bar height in base px at the 1180x500 layout.
const BASE = [1180, 500], MIN_UI = 0.85, MIN_VIEW_W = 440;
const TABS = [['evidence', 78], ['journal', 185], ['lab', 277], ['body', 358], ['restjog', 434], ['repair', 515], ['limiting', 617]];
function scale(w, h, dpr) { return Math.min(Math.max(Math.min(w * dpr / BASE[0], h * dpr / BASE[1]), MIN_UI * dpr), w * dpr / MIN_VIEW_W); }
(async () => {
	const browser = await chromium.launch({ channel: 'chrome', args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] });
	for (const [tag, query] of SETS) {
	for (const [w, h, dpr] of SIZES) {
		const ctx = await browser.newContext({ viewport: { width: w + 20, height: h + 80 }, deviceScaleFactor: dpr });
		const page = await ctx.newPage();
		const logs = [];
		page.on('console', m => logs.push(m.text()));
		await page.goto(`http://127.0.0.1:${port}/harness.html?q=${encodeURIComponent(query)}&w=${w}&h=${h}`);
		const t0 = Date.now();
		while (!logs.some(l => l.includes('elyse: boot ok')) && Date.now() - t0 < 60000) { await page.waitForTimeout(250); }
		await page.waitForTimeout(800);
		const frame = await page.$('#game');
		const box = await frame.boundingBox();
		const k = scale(w, h, dpr) / dpr;   // CSS px per base px
		for (const [name, x] of TABS) {
			await page.mouse.click(box.x + x * k, box.y + 51 * k);
			await page.waitForTimeout(400);
			await frame.screenshot({ path: `${out}/f_${tag}${w}x${h}@${dpr}_${name}.png` });
		}
		await ctx.close();
	}
	}
	await browser.close();
})();
