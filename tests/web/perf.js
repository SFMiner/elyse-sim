// Performance numbers for the Elyse Web Release export. Measures only; it asserts nothing and never uses a release code.
// Usage (from the project root, after exporting "Web Release" into build/release):  bash tests/web/run_perf.sh
// Reports: file sizes (raw and gzip), cold boot time (to the boot log line) at 1x and 4x CPU slowdown, and frame times
// for three heavy views (Body tab, mitochondrion atom view, Rest / Jog) at 1x and 4x. Chrome here renders with the
// software GL path (swiftshader), so absolute frame rates are lower than on a machine with a GPU; compare, do not trust.
const { chromium } = require('playwright');
const fs = require('fs');
const zlib = require('zlib');
const port = process.env.PORT || '8842';
const base = `http://127.0.0.1:${port}/harness.html`;
const dir = process.argv[2] || 'build/perf/game';
const SECONDS = 5;

function median(a) { const s = [...a].sort((x, y) => x - y); return s[Math.floor(s.length / 2)]; }
function pct(a, p) { const s = [...a].sort((x, y) => x - y); return s[Math.min(s.length - 1, Math.floor(s.length * p))]; }

function sizes() {
	let rawTotal = 0, gzTotal = 0;
	const rows = [];
	for (const f of fs.readdirSync(dir).sort()) {
		if (f.endsWith('.import')) { continue; }
		const buf = fs.readFileSync(`${dir}/${f}`);
		const gz = zlib.gzipSync(buf, { level: 6 }).length;
		rawTotal += buf.length; gzTotal += gz;
		rows.push(`  ${f.padEnd(36)} ${String(buf.length).padStart(10)} raw ${String(gz).padStart(10)} gzip`);
	}
	console.log(rows.join('\n'));
	console.log(`  TOTAL ${(rawTotal / 1048576).toFixed(2)} MB raw, ${(gzTotal / 1048576).toFixed(2)} MB gzip (level 6)`);
}

async function open(browser, query, rate) {
	const ctx = await browser.newContext({ viewport: { width: 1200, height: 560 } });
	const page = await ctx.newPage();
	const logs = [];
	page.on('console', m => logs.push(m.text()));
	if (rate > 1) { const c = await ctx.newCDPSession(page); await c.send('Emulation.setCPUThrottlingRate', { rate }); }
	const t0 = Date.now();
	await page.goto(`${base}?q=${encodeURIComponent(query)}&w=1180&h=500`);
	while (!logs.some(l => l.includes('elyse: boot ok')) && Date.now() - t0 < 120000) { await page.waitForTimeout(100); }
	const boot = Date.now() - t0;
	await page.waitForTimeout(800);
	return { ctx, page, boot, ok: logs.some(l => l.includes('elyse: boot ok')) };
}

async function frames(page, seconds) {
	const frame = page.frames().find(f => f.url().includes('game/index.html')) || page.mainFrame();
	return await frame.evaluate(async (secs) => {
		return await new Promise(resolve => {
			const t = []; let last = performance.now(); const end = last + secs * 1000;
			function step(now) { t.push(now - last); last = now; if (now < end) { requestAnimationFrame(step); } else { resolve(t.slice(1)); } }
			requestAnimationFrame(step);
		});
	}, seconds);
}

function line(label, t) {
	const total = t.reduce((a, b) => a + b, 0);
	const fps = t.length / (total / 1000);
	return `  ${label.padEnd(34)} ${fps.toFixed(1).padStart(5)} fps   median ${median(t).toFixed(1).padStart(6)} ms   p95 ${pct(t, 0.95).toFixed(1).padStart(6)} ms   worst ${Math.max(...t).toFixed(0).padStart(5)} ms   frames over 50 ms: ${t.filter(x => x > 50).length}/${t.length}`;
}

const VIEWS = [
	{ name: 'Default lesson 1.2 (reference)', query: '', steps: [] },
	{ name: 'Body tab (lesson 2.2)', query: 'lesson=2_2', steps: [[358, 51]] },
	{ name: 'Mitochondrion atom view (3.2)', query: 'lesson=3_2', steps: [[358, 51], [984, 82], [330, 303]] },
	{ name: 'Rest / Jog at Jog (3.1)', query: 'lesson=3_1', steps: [[450, 51], [245, 136]], settle: [0, 12000] },
];

(async () => {
	console.log(`Files in ${dir}`);
	sizes();
	const browser = await chromium.launch({ channel: 'chrome', args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] });
	for (const rate of [1, 4]) {
		console.log(`\nCold boot to the boot line, CPU slowdown ${rate}x (new browser context each time, local server, no compression)`);
		const times = [];
		for (let i = 0; i < 3; i++) { const s = await open(browser, '', rate); times.push(s.boot); if (!s.ok) { console.log('  (boot line not seen)'); } await s.ctx.close(); }
		console.log(`  ${times.map(x => (x / 1000).toFixed(2) + ' s').join(', ')}   median ${(median(times) / 1000).toFixed(2)} s`);
	}
	for (const rate of [1, 4]) {
		console.log(`\nFrame times over ${SECONDS} s, CPU slowdown ${rate}x`);
		for (const v of VIEWS) {
			const s = await open(browser, v.query, rate);
			for (const [x, y] of v.steps) { await s.page.click('#game', { position: { x, y } }); await s.page.waitForTimeout(700); }
			const during = await frames(s.page, SECONDS);
			console.log(line(v.name + (v.settle ? ', first 5 s' : ''), during));
			if (v.settle) {
				await s.page.waitForTimeout(v.settle[1]);
				console.log(line(v.name + ', after 12 s', await frames(s.page, SECONDS)));
			}
			await s.ctx.close();
		}
	}
	await browser.close();
})();
