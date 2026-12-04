// Browser smoke test for the Elyse web export. Usage (from the project root):
//   bash tests/web/run_web_smoke.sh
// Asserts: the boot line from _ready, no console error or SCRIPT ERROR, a non-blank canvas, class settings in the
// address work (lesson), Escape sends exactly one sims:leave-game, and a static view does not change by itself.
const { chromium } = require('playwright');
const port = process.env.PORT || '8841';
const shots = process.argv[2] || 'shots';
const base = `http://127.0.0.1:${port}/harness.html`;
let failures = 0;
// Click targets inside the 1180x500 game frame, measured from screenshots (see shots/web-elyse-unlocked-*.png).
const LAB_TAB = { x: 277, y: 51 }, COMMIT_WRONG = { x: 980, y: 358 }, COMMIT_DIABETES = { x: 980, y: 220 }, BODY_TAB = { x: 358, y: 51 }, MEMBRANE_BUTTON = { x: 866, y: 82 }, LIMITING_TAB = { x: 620, y: 51 };
// Removes a release code (raw or percent-encoded) from any text before it is printed. An empty code changes nothing.
function scrubWith(code, text) {
	let t = String(text);
	if (code === '') { return t; }
	for (const form of [code, encodeURIComponent(code)]) { t = t.split(form).join('<code>'); }
	return t;
}
function check(ok, label) { console.log((ok ? 'PASS ' : 'FAIL ') + label); if (!ok) { failures++; } }
async function boot(browser, query) {
	const ctx = await browser.newContext({ viewport: { width: 1200, height: 560 } });
	const page = await ctx.newPage();
	const logs = [], errors = [];
	page.on('console', m => { logs.push(m.text()); if (m.type() === 'error' && !m.text().startsWith('Failed to load resource')) { errors.push(m.text()); } else if (m.type() === 'error') { console.log('NOTE console: ' + m.text() + ' ' + JSON.stringify(m.location())); } });
	page.on('response', r => { if (r.status() >= 400) { errors.push('HTTP ' + r.status() + ' ' + r.url()); console.log('NOTE http ' + r.status() + ' ' + r.url()); } });
	page.on('pageerror', e => errors.push(String(e)));
	await page.goto(`${base}?q=${encodeURIComponent(query)}&w=1180&h=500`);
	const t0 = Date.now();
	while (!logs.some(l => l.includes('elyse: boot ok')) && Date.now() - t0 < 60000) { await page.waitForTimeout(250); }
	await page.waitForTimeout(500);
	return { ctx, page, logs, errors };
}
(async () => {
	// The scrub itself, with a fake code, on every run (the real code is not needed to prove it works).
	const fake = 'Fake-Code_0123456789';
	const addr = 'http://127.0.0.1:8841/harness.html?q=' + encodeURIComponent('lesson=3_5&release=' + fake);
	check(!scrubWith(fake, 'goto ' + addr + ' failed').includes(fake), 'scrub: a code inside an address is removed');
	check(!scrubWith(fake, 'raw ' + fake + ' and again ' + fake).includes(fake), 'scrub: every raw occurrence is removed');
	check(!scrubWith('a b&c', 'x=' + encodeURIComponent('a b&c')).includes(encodeURIComponent('a b&c')), 'scrub: a percent-encoded code is removed');
	check(scrubWith('', 'plain text stays') === 'plain text stays', 'scrub: an empty code leaves the text alone');
	check(scrubWith(fake, 'nothing secret here') === 'nothing secret here', 'scrub: text without the code is unchanged');
	const browser = await chromium.launch({ channel: 'chrome', args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] });
	let s = await boot(browser, '');
	check(s.logs.some(l => l.includes('elyse: boot ok lesson=1_2')), 'boots at the default lesson 1.2 (boot line seen)');
	check(s.errors.length === 0 && !s.logs.some(l => l.includes('SCRIPT ERROR')), 'no console error or SCRIPT ERROR' + (s.errors.length ? ': ' + s.errors.join(' | ') : ''));
	const frame = await s.page.$('#game');
	const a = await frame.screenshot();
	check(a.length > 4000, 'canvas is not blank (' + a.length + ' bytes)');
	await frame.screenshot({ path: `${shots}/web-elyse-1_2.png` });
	await s.page.waitForTimeout(2500);
	check(Buffer.compare(a, await frame.screenshot()) === 0, 'nothing changes by itself for 2.5 s');
	await s.page.click('#game', { position: { x: 600, y: 300 } });
	const leaves = await s.page.evaluate(() => window.leaveCount);
	await s.page.keyboard.press('Escape');
	await s.page.waitForTimeout(500);
	check((await s.page.evaluate(() => window.leaveCount)) === leaves + 1, 'Escape sends exactly one sims:leave-game');
	await s.ctx.close();
	s = await boot(browser, 'lesson=1_3&hint=blue');
	check(s.logs.some(l => l.includes('elyse: boot ok lesson=1_3')), 'class setting lesson=1_3 applied');
	check(s.errors.length === 0, 'no errors with class settings');
	await (await s.page.$('#game')).screenshot({ path: `${shots}/web-elyse-1_3.png` });
	await s.ctx.close();
	s = await boot(browser, 'lesson=bogus&mode=weird');
	check(s.logs.some(l => l.includes('elyse: boot ok lesson=1_2')), 'bad class settings fall back to 1.2');
	await s.ctx.close();
	// Body views (digestive module through ArtLib in the lean web template): boots clean, draws, Escape still leaves once.
	s = await boot(browser, 'lesson=2_2');
	check(s.logs.some(l => l.includes('elyse: body ok modules=') && l.includes('modules=digestive,respiratory,circulatory') && l.includes('tissue=yes')), 'lesson 2.2: body views built (three module adapters, tissue gates and cells)');
	check(s.errors.length === 0 && !s.logs.some(l => l.includes('SCRIPT ERROR')), 'lesson 2.2: no console error or SCRIPT ERROR' + (s.errors.length ? ': ' + s.errors.join(' | ') : ''));
	await s.page.click('#game', { position: { x: 600, y: 300 } });
	const leaves22 = await s.page.evaluate(() => window.leaveCount);
	await s.page.keyboard.press('Escape');
	await s.page.waitForTimeout(500);
	check((await s.page.evaluate(() => window.leaveCount)) === leaves22 + 1, 'lesson 2.2: Escape sends exactly one sims:leave-game');
	await s.ctx.close();
	// Lesson 2.4: the Compare section (EvidencePanel and its model) parses and builds in the lean web template.
	s = await boot(browser, 'lesson=2_4');
	check(s.logs.some(l => l.includes('elyse: body ok modules=digestive,respiratory,circulatory')), 'lesson 2.4: body views and the Compare section built');
	check(s.errors.length === 0 && !s.logs.some(l => l.includes('SCRIPT ERROR')), 'lesson 2.4: no console error or SCRIPT ERROR' + (s.errors.length ? ': ' + s.errors.join(' | ') : ''));
	await s.ctx.close();
	// Lesson 2.1: tissue views only, no anatomy modules yet.
	s = await boot(browser, 'lesson=2_1');
	check(s.logs.some(l => l.includes('elyse: body ok modules=none tissue=yes')), 'lesson 2.1: tissue gates and cells only');
	check(s.errors.length === 0 && !s.logs.some(l => l.includes('SCRIPT ERROR')), 'lesson 2.1: no console error or SCRIPT ERROR' + (s.errors.length ? ': ' + s.errors.join(' | ') : ''));
	await s.ctx.close();
	// Lesson 3.1: the Rest / Jog tab and the cell switches build and work in the lean web template.
	s = await boot(browser, 'lesson=3_1');
	check(s.logs.some(l => l.includes('elyse: chapter3 ok activity=yes')) && s.logs.some(l => l.includes('elyse: chapter3 ok switches=yes')), 'lesson 3.1: the Rest / Jog tab and the cell switches are built');
	await s.page.click('#game', { position: { x: 450, y: 51 } });
	await s.page.waitForTimeout(600);
	await s.page.click('#game', { position: { x: 245, y: 136 } });
	await s.page.waitForTimeout(600);
	await (await s.page.$('#game')).screenshot({ path: `${shots}/web-elyse-3_1-jog.png` });
	await s.page.click('#game', { position: { x: 358, y: 51 } });
	await s.page.waitForTimeout(600);
	await s.page.click('#game', { position: { x: 984, y: 82 } });
	await s.page.waitForTimeout(600);
	await s.page.click('#game', { position: { x: 60, y: 351 } });
	await s.page.waitForTimeout(600);
	check(s.logs.some(l => l.includes('elyse: cell switch brain glucose off')), 'lesson 3.1: a cell switch turns off when pressed');
	await (await s.page.$('#game')).screenshot({ path: `${shots}/web-elyse-3_1-cells.png` });
	check(s.errors.length === 0 && !s.logs.some(l => l.includes('SCRIPT ERROR')), 'lesson 3.1: no console error or SCRIPT ERROR' + (s.errors.length ? ': ' + s.errors.join(' | ') : ''));
	const leaves31 = await s.page.evaluate(() => window.leaveCount);
	await s.page.keyboard.press('Escape');
	await s.page.waitForTimeout(500);
	check((await s.page.evaluate(() => window.leaveCount)) === leaves31 + 1, 'lesson 3.1: Escape sends exactly one sims:leave-game');
	await s.ctx.close();
	// Lesson 3.2: the mitochondrion atom view builds and steps in the lean web template.
	s = await boot(browser, 'lesson=3_2');
	check(s.logs.some(l => l.includes('elyse: chapter3 ok mitochondrion=yes')), 'lesson 3.2: the mitochondrion view is built');
	await s.page.click('#game', { position: { x: 358, y: 51 } });
	await s.page.waitForTimeout(600);
	await s.page.click('#game', { position: { x: 984, y: 82 } });
	await s.page.waitForTimeout(600);
	await s.page.click('#game', { position: { x: 330, y: 303 } });
	await s.page.waitForTimeout(800);
	await (await s.page.$('#game')).screenshot({ path: `${shots}/web-elyse-3_2-before.png` });
	await s.page.click('#game', { position: { x: 634, y: 123 } });
	await s.page.waitForTimeout(500);
	await s.page.click('#game', { position: { x: 634, y: 123 } });
	await s.page.waitForTimeout(800);
	check(s.logs.some(l => l.includes('elyse: mitochondrion step 3')), 'lesson 3.2: Look inside, then Next step twice, reaches the After step');
	await (await s.page.$('#game')).screenshot({ path: `${shots}/web-elyse-3_2-after.png` });
	check(s.errors.length === 0 && !s.logs.some(l => l.includes('SCRIPT ERROR')), 'lesson 3.2: no console error or SCRIPT ERROR' + (s.errors.length ? ': ' + s.errors.join(' | ') : ''));
	await s.ctx.close();
	// Lesson 3.3: the Repair tab builds and mends the injured cell in the lean web template.
	s = await boot(browser, 'lesson=3_3');
	check(s.logs.some(l => l.includes('elyse: chapter3 ok repair=yes')), 'lesson 3.3: the repair panel is built');
	await s.page.click('#game', { position: { x: 515, y: 51 } });
	await s.page.waitForTimeout(600);
	for (let i = 0; i < 4; i++) {
		await s.page.click('#game', { position: { x: 521, y: 136 } });
		await s.page.waitForTimeout(150);
	}
	await (await s.page.$('#game')).screenshot({ path: `${shots}/web-elyse-3_3-mending.png` });
	for (let i = 0; i < 4; i++) {
		await s.page.click('#game', { position: { x: 521, y: 136 } });
		await s.page.waitForTimeout(150);
	}
	check(s.logs.some(l => l.includes('elyse: repair step 8 of 8')), 'lesson 3.3: eight presses of Next step mend the cell (8 of 8)');
	await (await s.page.$('#game')).screenshot({ path: `${shots}/web-elyse-3_3-mended.png` });
	check(s.errors.length === 0 && !s.logs.some(l => l.includes('SCRIPT ERROR')), 'lesson 3.3: no console error or SCRIPT ERROR' + (s.errors.length ? ': ' + s.errors.join(' | ') : ''));
	await s.ctx.close();
	// Lessons 3.4 and 3.5: the athlete, the Case closed line and the limiting-factor puzzle build in the lean web template.
	// (3.5 walks the six cards by clicking, so a wrong click position fails the test rather than passing by luck.)
	s = await boot(browser, 'lesson=3_4');
	check(s.logs.some(l => l.includes('elyse: chapter3 ok activity=yes')) && !s.logs.some(l => l.includes('elyse: chapter3 ok limiting=yes')), 'lesson 3.4: the Rest / Jog panel is built and the puzzle is not');
	await (await s.page.$('#game')).screenshot({ path: `${shots}/web-elyse-3_4-board.png` });
	check(s.errors.length === 0 && !s.logs.some(l => l.includes('SCRIPT ERROR')), 'lesson 3.4: no console error or SCRIPT ERROR' + (s.errors.length ? ': ' + s.errors.join(' | ') : ''));
	await s.ctx.close();
	s = await boot(browser, 'lesson=3_5');
	check(s.logs.some(l => l.includes('elyse: chapter3 ok limiting=yes')), 'lesson 3.5: the limiting-factor panel is built');
	await s.page.click('#game', { position: { x: LIMITING_TAB.x, y: LIMITING_TAB.y } });
	await s.page.waitForTimeout(600);
	await s.page.click('#game', { position: { x: 55, y: 268 } });
	await s.page.waitForTimeout(150);
	await s.page.click('#game', { position: { x: 510, y: 268 } });
	await s.page.waitForTimeout(150);
	await (await s.page.$('#game')).screenshot({ path: `${shots}/web-elyse-3_5-card.png` });
	const leaves35 = await s.page.evaluate(() => window.leaveCount);
	await s.page.keyboard.press('Escape');
	await s.page.waitForTimeout(300);
	check((await s.page.evaluate(() => window.leaveCount)) === leaves35 + 1, 'lesson 3.5: Escape sends exactly one sims:leave-game');
	check(s.errors.length === 0 && !s.logs.some(l => l.includes('SCRIPT ERROR')), 'lesson 3.5: no console error or SCRIPT ERROR' + (s.errors.length ? ': ' + s.errors.join(' | ') : ''));
	await s.ctx.close();
	// The diagnosis safeguard: at 2.7 and in the sandbox, no code and a wrong code both leave Elyse's results locked.
	for (const [q, label] of [['lesson=2_7', 'lesson=2_7 with no release code'], ['lesson=2_7&release=WrongCodeWrongCode12', 'lesson=2_7 with a wrong release code'],
			['lesson=sandbox', 'lesson=sandbox with no release code'], ['lesson=3_5&mode=projection&release=WrongCodeWrongCode12', 'projection with a wrong release code'],
			['lesson=2_7&release=not%20valid!', 'a malformed release value']]) {
		s = await boot(browser, q);
		check(s.logs.some(l => l.includes('elyse: boot ok') && l.includes('case=locked')), label + ': case is locked');
		check(s.errors.length === 0, label + ': no errors');
		await s.ctx.close();
	}
	// Optional unlocked pass. Needs the real release code in the environment (never in a file, a log or a screenshot name):
	//   $env:ELYSE_RELEASE_CODE = Read-Host ...   (see docs/RELEASE_CODE.md)
	// Skipped, with a message, when the variable is unset. Everything printed here is scrubbed of the code.
	const code = process.env.ELYSE_RELEASE_CODE || '';
	if (code === '') {
		console.log('SKIP unlocked Lab Report pass: ELYSE_RELEASE_CODE is not set');
	} else {
		const scrub = t => scrubWith(code, t);
		try {
		s = await boot(browser, 'lesson=3_5&mode=projection&release=' + code);
		const seen = t => s.logs.some(l => l.includes(t));
		const count = t => s.logs.filter(l => l.includes(t)).length;
		check(seen('elyse: boot ok lesson=3_5 case=open'), 'unlocked: the case opens with the real code (if this fails, the code is wrong or release.json was not replaced)');
		if (seen('case=open')) {
			const clickAt = async (x, y) => { await s.page.click('#game', { position: { x, y } }); await s.page.waitForTimeout(700); };
			await clickAt(LAB_TAB.x, LAB_TAB.y);
			check(count('elyse: lab report open rows=5') >= 2, 'unlocked: the Lab Report tab opens with the grid (4 conditions and Elyse; rebuilt when shown)');
			await (await s.page.$('#game')).screenshot({ path: `${shots}/web-elyse-unlocked-lab.png` });
			await clickAt(COMMIT_WRONG.x, COMMIT_WRONG.y);
			check(seen('elyse: commit asthma ok=no'), 'unlocked: a wrong commit is refused');
			await clickAt(COMMIT_DIABETES.x, COMMIT_DIABETES.y);
			check(seen('elyse: commit diabetes ok=yes'), 'unlocked: committing diabetes is accepted');
			await (await s.page.$('#game')).screenshot({ path: `${shots}/web-elyse-unlocked-committed.png` });
			await clickAt(BODY_TAB.x, BODY_TAB.y);
			await clickAt(MEMBRANE_BUTTON.x, MEMBRANE_BUTTON.y);
			check(seen('elyse: membrane view for Elyse open'), 'unlocked: the membrane view for Elyse is bound after the commit');
			await (await s.page.$('#game')).screenshot({ path: `${shots}/web-elyse-unlocked-membrane.png` });
		}
		const bad = s.errors.map(scrub);
		check(bad.length === 0 && !s.logs.some(l => l.includes('SCRIPT ERROR')), 'unlocked: no console error or SCRIPT ERROR' + (bad.length ? ': ' + bad.join(' | ') : ''));
		await s.ctx.close();
		} catch (e) {
			check(false, 'unlocked: pass stopped: ' + scrub(e && e.message ? e.message : e).split('\n')[0]);   // a Playwright error can quote the address
		}
	}
	await browser.close();
	console.log(failures === 0 ? 'ALL BROWSER CHECKS PASSED' : failures + ' BROWSER CHECK(S) FAILED');
	process.exit(failures === 0 ? 0 : 1);
})();
