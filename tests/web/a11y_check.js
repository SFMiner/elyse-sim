// Phase 5 step 5.3: what the page gives a screen reader. Opens the exported game page on its own (loading, then running):
//   1. axe-core (WCAG 2.0/2.1/2.2 A and AA) on the page shell: any violation fails;
//   2. the browser's accessibility tree: the canvas and the two live regions must be there with names;
//   3. the live regions work: window.skAnnounce("...") shows up in the polite / assertive region.
// It also prints every node a screen reader can reach, so the report can say what the game itself contributes (nothing inside the canvas).
// Usage (site served on PORT, as run_web_smoke.sh does): node tests/web/a11y_check.js
const { chromium } = require('playwright');
const { AxeBuilder } = require('@axe-core/playwright');
const port = process.env.PORT || '8841';
let failures = 0;
function check(ok, label) { console.log((ok ? 'PASS ' : 'FAIL ') + label); if (!ok) { failures++; } }
(async () => {
	const browser = await chromium.launch({ channel: 'chrome', args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] });
	const ctx = await browser.newContext({ viewport: { width: 1220, height: 600 } });
	const page = await ctx.newPage();
	const logs = [];
	page.on('console', m => logs.push(m.text()));
	for (const [label, wait] of [['loading', 200], ['running', 0]]) {
		await page.goto(`http://127.0.0.1:${port}/game/index.html?lesson=3_5`);
		if (label === 'running') {
			const t0 = Date.now();
			while (!logs.some(l => l.includes('elyse: boot ok')) && Date.now() - t0 < 60000) { await page.waitForTimeout(250); }
			await page.waitForTimeout(1000);
		} else { await page.waitForTimeout(wait); }
		const result = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa']).analyze();
		for (const v of result.violations) { console.log(`  axe ${label}: ${v.id} (${v.impact}): ${v.help} -> ${v.nodes.map(n => n.target.join(' ')).join(', ')}`); }
		check(result.violations.length === 0, `axe, page ${label}: no WCAG A/AA violations (${result.passes.length} rules passed)`);
	}
	// what a screen reader can reach, from the browser's own accessibility tree
	const cdp = await ctx.newCDPSession(page);
	const { nodes } = await cdp.send('Accessibility.getFullAXTree');
	const seen = nodes.filter(n => !n.ignored && n.role && !['none', 'generic', 'InlineTextBox', 'RootWebArea'].includes(n.role.value));
	console.log('SCREEN READER NODES (role: name):');
	for (const n of seen) { console.log(`  ${n.role.value}: ${n.name ? n.name.value : ''}`); }
	const canvas = seen.find(n => n.name && /Elyse|simulation/i.test(n.name.value) && n.role.value !== 'heading' && n.role.value !== 'status');
	check(!!canvas && canvas.name.value.length > 20, 'tree: the game canvas is reachable and has a name that says how to use it' + (canvas ? ` ("${canvas.name.value}")` : ''));
	check(seen.some(n => n.role.value === 'heading'), 'tree: the page has a heading');
	const inside = seen.filter(n => ['button', 'tab', 'link', 'checkbox', 'textbox'].includes(n.role.value) && !/progress/i.test(n.name ? n.name.value : '')).length;
	console.log(`INFO controls the screen reader can see inside the game: ${inside}`);
	// the live regions
	await page.evaluate(() => { window.skAnnounce('Polite test message', false); });
	await page.waitForTimeout(300);
	check((await page.textContent('#sk-status')) === 'Polite test message', 'live regions: a polite message reaches the polite region');
	await page.evaluate(() => { window.skAnnounce('Alert test message', true); });
	await page.waitForTimeout(300);
	check((await page.textContent('#sk-alert')) === 'Alert test message', 'live regions: an urgent message reaches the alert region');
	await browser.close();
	console.log(failures === 0 ? 'ALL A11Y PAGE CHECKS PASSED' : failures + ' A11Y PAGE CHECK(S) FAILED');
	process.exit(failures === 0 ? 0 : 1);
})();
