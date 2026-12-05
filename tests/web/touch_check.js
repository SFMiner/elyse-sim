// Phase 5 step 5.2 (GDD section 11, touch): a phone-sized touch screen (360x640 at DPR 2, hasTouch + isMobile) taps through one
// lesson per chapter and the Lesson 3.5 Check button. Each tap must change what is drawn, and nothing may log an error.
// Usage (from the project root, with the site served on PORT): node tests/web/touch_check.js [shots]
const { chromium } = require('playwright');
const port = process.env.PORT || '8841';
const shots = process.argv[2] || 'shots';
let failures = 0;
function check(ok, label) { console.log((ok ? 'PASS ' : 'FAIL ') + label); if (!ok) { failures++; } }
// Targets in CSS px inside the frame, measured from shots/frames/touch-*.png at 360x640 (the view is 440 base px wide).
const TAB_JOURNAL = [151, 42], TAB_BODY = [293, 42], ARROW_RIGHT = [353, 41], TAB_LIMITING_AFTER_3_ARROWS = [242, 42], ACTIVITY = [44, 259], CHECK_AFTER_ACTIVITY = [165, 259];   // card 1 (a body at Rest) is limited by Activity; once chosen its button widens, so Check moves right
async function boot(browser, query) {
	const ctx = await browser.newContext({ viewport: { width: 380, height: 720 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true });
	const page = await ctx.newPage();
	const logs = [], errors = [];
	page.on('console', m => { logs.push(m.text()); if (m.type() === 'error' && !m.text().startsWith('Failed to load resource')) { errors.push(m.text()); } });
	page.on('pageerror', e => errors.push(String(e)));
	await page.goto(`http://127.0.0.1:${port}/harness.html?q=${encodeURIComponent(query)}&w=360&h=640`);
	const t0 = Date.now();
	while (!logs.some(l => l.includes('elyse: boot ok')) && Date.now() - t0 < 60000) { await page.waitForTimeout(250); }
	await page.waitForTimeout(800);
	const frame = await page.$('#game');
	return { ctx, page, logs, errors, frame, box: await frame.boundingBox() };
}
async function tap(s, [x, y]) { await s.page.touchscreen.tap(s.box.x + x, s.box.y + y); await s.page.waitForTimeout(500); }
async function changed(s, action, label) {
	const before = await s.frame.screenshot();
	await action();
	const after = await s.frame.screenshot();
	check(Buffer.compare(before, after) !== 0, label);
	return after;
}
(async () => {
	const browser = await chromium.launch({ channel: 'chrome', args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] });
	let s = await boot(browser, 'lesson=1_3');
	check(s.logs.some(l => l.includes('elyse: boot ok lesson=1_3')), 'touch, Chapter 1 (lesson 1.3): boots');
	const j = await changed(s, () => tap(s, TAB_JOURNAL), 'touch, Chapter 1: tapping the Journal tab changes the view');
	await s.frame.screenshot({ path: `${shots}/touch-1_3-journal.png` });
	check(s.errors.length === 0, 'touch, Chapter 1: no console error' + (s.errors.length ? ': ' + s.errors.join(' | ') : ''));
	await s.ctx.close();
	s = await boot(browser, 'lesson=2_4');
	check(s.logs.some(l => l.includes('elyse: boot ok lesson=2_4')), 'touch, Chapter 2 (lesson 2.4): boots');
	await changed(s, () => tap(s, TAB_BODY), 'touch, Chapter 2: tapping the Body tab changes the view');
	await s.frame.screenshot({ path: `${shots}/touch-2_4-body.png` });
	check(s.errors.length === 0, 'touch, Chapter 2: no console error' + (s.errors.length ? ': ' + s.errors.join(' | ') : ''));
	await s.ctx.close();
	s = await boot(browser, 'lesson=3_5');
	check(s.logs.some(l => l.includes('elyse: boot ok lesson=3_5')), 'touch, Chapter 3 (lesson 3.5): boots');
	await changed(s, async () => { for (let i = 0; i < 3; i++) { await tap(s, ARROW_RIGHT); } }, 'touch, Chapter 3: the right tab arrow scrolls the tab bar');
	await changed(s, () => tap(s, TAB_LIMITING_AFTER_3_ARROWS), 'touch, Chapter 3: tapping the Limiting factor tab opens the puzzle');
	await s.frame.screenshot({ path: `${shots}/touch-3_5-limiting.png` });
	await changed(s, () => tap(s, ACTIVITY), 'touch, Chapter 3: tapping an answer (Activity) selects it');
	await changed(s, () => tap(s, CHECK_AFTER_ACTIVITY), 'touch, Chapter 3: tapping Check gives feedback');
	await s.frame.screenshot({ path: `${shots}/touch-3_5-checked.png` });
	check(s.errors.length === 0, 'touch, Chapter 3: no console error' + (s.errors.length ? ': ' + s.errors.join(' | ') : ''));
	await s.ctx.close();
	await browser.close();
	console.log(failures === 0 ? 'ALL TOUCH CHECKS PASSED' : failures + ' TOUCH CHECK(S) FAILED');
	process.exit(failures === 0 ? 0 : 1);
})();
