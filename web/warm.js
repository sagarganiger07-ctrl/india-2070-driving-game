// Browsers on Windows take seconds to compile each of the engine's graphics programs, and the engine asks for them
// one by one. This compiles the list in programs.json side by side while the game downloads, and hands the finished
// program over when the engine asks for the same source. Anything not on the list goes the normal way.
// The engine also builds a generic version of every material that it only draws with when a scene has baked
// lightmaps. This game has none, so those are never compiled. (tests: ?arg=..., counters in window.warm)
window.warm = {left: 0, total: 0, used: 0, skipped: 0, normal: 0, failed: 0, misused: 0};
window.startWarm = async function (canvas) {
	const stat = window.warm;
	const gl = canvas.getContext('webgl2', {alpha: false, antialias: false, depth: true, stencil: false, preserveDrawingBuffer: true, powerPreference: 'high-performance'});
	if (!gl) return;
	const R = WebGL2RenderingContext.prototype, par = gl.getExtension('KHR_parallel_shader_compile');
	// Once per frame the engine asks whether the scissor test is on. A browser only answers after the graphics chip
	// has caught up, which cost over 40% of the time. Keep track of it here instead.
	let scissor = false;
	gl.enable = c => { if (c === gl.SCISSOR_TEST) scissor = true; R.enable.call(gl, c); };
	gl.disable = c => { if (c === gl.SCISSOR_TEST) scissor = false; R.disable.call(gl, c); };
	gl.getParameter = q => q === gl.SCISSOR_TEST ? scissor : R.getParameter.call(gl, q);
	gl.isEnabled = c => c === gl.SCISSOR_TEST ? scissor : R.isEnabled.call(gl, c);
	const generic = t => t.includes('#define BASE_PASS') && !t.includes('#define DISABLE_LIGHTMAP');
	const source = new Map(), parts = new Map(), stand = new Map(), ready = new Map();
	const DEAD = {};
	const note = p => parts.get(p) || parts.set(p, {s: [], a: [], t: null}).get(p);
	const key = (v, f, a, t) => a.join() + '|' + (t ? t.join() : '') + '|' + v.length + '|' + f.length + '|' + v + f;

	function start(e) {
		if (e.p) return e.p;
		const p = e.p = R.createProgram.call(gl);
		for (const [type, text] of [[gl.VERTEX_SHADER, e.v], [gl.FRAGMENT_SHADER, e.f]]) {
			const s = R.createShader.call(gl, type);
			R.shaderSource.call(gl, s, text); R.compileShader.call(gl, s); R.attachShader.call(gl, p, s); R.deleteShader.call(gl, s);
		}
		for (const [i, n] of e.a) R.bindAttribLocation.call(gl, p, i, n);
		if (e.t) R.transformFeedbackVaryings.call(gl, p, e.t[0], e.t[1]);
		R.linkProgram.call(gl, p);
		return p;
	}
	// Shaders are only remembered; they are compiled at link time if no finished program matches.
	const real = new Set();
	const compile = s => { if (!real.has(s)) { real.add(s); R.shaderSource.call(gl, s, source.get(s)); R.compileShader.call(gl, s); } };
	gl.shaderSource = (s, t) => { source.set(s, t); real.delete(s); };
	gl.compileShader = () => {};
	gl.getShaderParameter = (s, q) => q === gl.COMPILE_STATUS && !real.has(s) ? true : R.getShaderParameter.call(gl, s, q);
	gl.getShaderInfoLog = s => real.has(s) ? R.getShaderInfoLog.call(gl, s) : '';
	gl.attachShader = (p, s) => { note(p).s.push(s); R.attachShader.call(gl, p, s); };
	gl.bindAttribLocation = (p, i, n) => { note(p).a.push([i, n]); R.bindAttribLocation.call(gl, p, i, n); };
	gl.transformFeedbackVaryings = (p, v, m) => { note(p).t = [v, m]; R.transformFeedbackVaryings.call(gl, p, v, m); };
	gl.linkProgram = p => {
		const n = note(p), type = t => n.s.find(s => R.getShaderParameter.call(gl, s, gl.SHADER_TYPE) === t);
		const vs = type(gl.VERTEX_SHADER), fs = type(gl.FRAGMENT_SHADER), v = source.get(vs), f = source.get(fs);
		stand.delete(p);
		if (generic(f)) { stat.skipped++; stand.set(p, DEAD); return; }
		const k = key(v, f, n.a, n.t), e = ready.get(k);
		if (e) {
			ready.delete(k);
			if (R.getProgramParameter.call(gl, start(e), gl.LINK_STATUS)) { stat.used++; stand.set(p, e.p); return; }
			stat.failed++;
		}
		stat.normal++;
		compile(vs); compile(fs);
		R.linkProgram.call(gl, p);
	};
	const none = {getProgramParameter: q => q === gl.LINK_STATUS ? true : 0, getProgramInfoLog: () => '', getUniformBlockIndex: () => gl.INVALID_INDEX, getAttribLocation: () => -1};
	for (const f of ['getProgramParameter', 'getProgramInfoLog', 'getUniformLocation', 'getActiveUniform', 'getActiveUniforms', 'getUniformIndices', 'getUniformBlockIndex',
		'getActiveUniformBlockParameter', 'getActiveUniformBlockName', 'uniformBlockBinding', 'getAttribLocation', 'getActiveAttrib', 'getFragDataLocation', 'getTransformFeedbackVarying', 'validateProgram'])
		gl[f] = (p, ...a) => {
			const q = stand.get(p);
			if (q === DEAD) return none[f] ? none[f](...a) : null;
			return R[f].call(gl, q || p, ...a);
		};
	// The engine binds skipped programs while setting them up. Only drawing with one would be a mistake: report it.
	const draws = ['drawElements', 'drawElementsInstanced', 'drawArrays', 'drawArraysInstanced'];
	let dead = false;
	gl.useProgram = p => {
		const q = p && stand.get(p);
		if ((q === DEAD) !== dead) {
			dead = !dead;
			for (const f of draws) if (dead) gl[f] = () => { if (!stat.misused++) console.warn('a skipped graphics program was needed'); }; else delete gl[f];
		}
		R.useProgram.call(gl, dead ? null : q || p);
	};
	gl.deleteProgram = p => {
		const q = stand.get(p);
		if (q && q !== DEAD) R.deleteProgram.call(gl, q);
		stand.delete(p); parts.delete(p);
		R.deleteProgram.call(gl, p);
	};

	const d = await (await fetch('programs.json')).json();
	const text = d.shaders.map(r => { const o = []; for (let i = 0; i < r.length; i += 2) for (let k = 0; k < r[i + 1]; k++) o.push(d.lines[r[i] + k]); return o.join('\n'); });
	const list = d.programs.map(([v, f, a, t]) => ({v: text[v], f: text[f], a, t}));
	for (const e of list) ready.set(key(e.v, e.f, e.a, e.t), e);
	if (!par) return;   // without this extension, asking whether a program is done would stop the page
	const wait = async (some, count) => {
		some.forEach(start);
		while (some.length) {
			await new Promise(r => setTimeout(r, 50));
			some = some.filter(e => !R.getProgramParameter.call(gl, e.p, par.COMPLETION_STATUS_KHR));
			if (count) stat.left = some.length;
		}
	};
	stat.total = stat.left = d.first;
	await wait(list.slice(0, d.first), true);
	// The rest is only needed in the city: a few at a time in the menu, and one now and then while driving,
	// because compiling takes a third of the frame rate.
	while (!window.gameShown) await new Promise(r => setTimeout(r, 200));
	for (let i = d.first; i < list.length;) {
		const n = window.gamePlaying ? 1 : 4;
		const some = list.slice(i, i + n).filter(e => !e.p);
		i += n;
		await wait(some);
		if (some.length && window.gamePlaying) await new Promise(r => setTimeout(r, 1500));
	}
	stat.done = true;
};
