// Phase 5 step 5.2 (GDD section 11, touch): a phone-sized touch screen (360x640 at DPR 2, hasTouch + isMobile) taps through one
// lesson per chapter and the Lesson 3.5 Check button. Each tap must change what is drawn, and nothing may log an error.
// Usage (from the project root, with the site served on PORT): node tests/web/touch_check.js [shots]
const { chromium } = require('playwright');
const port = process.env.PORT || '8841';
const shots = process.argv[2] || 'shots';
let failures = 0;
function check(ok, label) { console.log((ok ? 'PASS ' : 'FAIL ') + label); if (!ok) { failures++; } }
// Targets in CSS px inside the frame, measured from shots/frames/touch-*.png at 360x640 (the view is 440 base px wide).
const TAB_JOURNAL = [151, 51], TAB_BODY_AFTER_1_ARROW = [179, 51], ARROW_RIGHT = [338, 51], TAB_LIMITING_AFTER_5_ARROWS = [194, 51], ACTIVITY = [44, 279], CHECK_AFTER_ACTIVITY = [165, 279];   // card 1 (a body at Rest) is limited by Activity; once chosen its button widens, so Check moves right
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
// A one-finger drag from (x0,y0) to (x1,y1) in CSS px inside the frame, sent as real touch events through the DevTools protocol.
async function swipe(s, [x0, y0], [x1, y1]) {
	const cdp = await s.ctx.newCDPSession(s.page);
	const at = (x, y) => [{ x: s.box.x + x, y: s.box.y + y, id: 1 }];
	await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: at(x0, y0) });
	for (let i = 1; i <= 10; i++) {
		await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: at(x0 + (x1 - x0) * i / 10, y0 + (y1 - y0) * i / 10) });
		await s.page.waitForTimeout(16);
	}
	await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
	await s.page.waitForTimeout(500);
}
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
	await changed(s, async () => { await tap(s, ARROW_RIGHT); await tap(s, TAB_BODY_AFTER_1_ARROW); }, 'touch, Chapter 2: the right tab arrow, then tapping the Body tab, changes the view');
	await s.frame.screenshot({ path: `${shots}/touch-2_4-body.png` });
	// The strip with the right-hand controls (Digestive, Respiratory, ...), cropped inside the frame so the focus border cannot count.
	const strip = () => s.page.screenshot({ clip: { x: s.box.x + 20, y: s.box.y + 78, width: s.box.width - 40, height: 40 } });
	const strip_before = await strip();
	await swipe(s, [300, 580], [40, 580]);   // starts on empty ground below the picture: a label would take the touch
	check(Buffer.compare(strip_before, await strip()) !== 0, 'touch, Chapter 2: a sideways swipe scrolls the Body tab so its right-hand controls come into view');
	await s.frame.screenshot({ path: `${shots}/touch-2_4-body-swiped.png` });
	check(s.errors.length === 0, 'touch, Chapter 2: no console error' + (s.errors.length ? ': ' + s.errors.join(' | ') : ''));
	await s.ctx.close();
	s = await boot(browser, 'lesson=3_5');
	check(s.logs.some(l => l.includes('elyse: boot ok lesson=3_5')), 'touch, Chapter 3 (lesson 3.5): boots');
	await changed(s, async () => { for (let i = 0; i < 5; i++) { await tap(s, ARROW_RIGHT); } }, 'touch, Chapter 3: the right tab arrow (five taps) scrolls the tab bar');
	await changed(s, () => tap(s, TAB_LIMITING_AFTER_5_ARROWS), 'touch, Chapter 3: tapping the Limiting factor tab opens the puzzle');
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
