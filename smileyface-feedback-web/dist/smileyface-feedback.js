// src/account.ts
var e = "smileyface-feedback:feedback-token";
function t(e, t) {
	try {
		if (String(e) === "") return null;
		let n = new URL(e);
		return n.pathname = `${n.pathname.replace(/\/+$/, "")}/${t}`, n.href;
	} catch {
		return null;
	}
}
async function n(e, n) {
	let r = await l(t(e, "code"), { email: n });
	return r?.ok ? null : r?.status === 404 ? "noAccount" : r?.status === 429 ? "tooMany" : "failed";
}
async function r(e, n, r) {
	let i = await l(t(e, "session"), {
		email: n,
		code: r
	});
	if (i?.status === 400 || i?.status === 401) return "wrongCode";
	if (i?.status === 429) return "tooMany";
	if (i?.status === 403) {
		let e = await i.json().catch(() => null);
		return (typeof e == "object" && e ? e.error : null) === "not_member" ? "notMember" : "failed";
	}
	return i?.ok && u(await i.json().catch(() => null)) || "failed";
}
function i(e = Date.now()) {
	let t = a();
	return t && Date.parse(t.expiresAt) > e ? t : (t && o(null), null);
}
function a() {
	try {
		return localStorage.removeItem("smileyface-feedback:account"), u(JSON.parse(localStorage.getItem(e) ?? "null"));
	} catch {
		return null;
	}
}
function o(t) {
	try {
		t ? localStorage.setItem(e, JSON.stringify(t)) : localStorage.removeItem(e);
	} catch {}
}
function s(e) {
	return e.name.trim() || e.email;
}
function c(e) {
	return e.split(/[\s@._-]+/).filter(Boolean).slice(0, 2).map((e) => [...e][0].toUpperCase()).join("") || "?";
}
async function l(e, t) {
	if (!e) return null;
	try {
		return await fetch(e, {
			method: "POST",
			headers: { "content-type": "application/json" },
			body: JSON.stringify(t),
			credentials: "omit",
			redirect: "manual"
		});
	} catch {
		return null;
	}
}
function u(e) {
	if (typeof e != "object" || !e) return null;
	let { token: t, expiresAt: n, account: r } = e;
	if (typeof t != "string" || t === "" || typeof n != "string" || Number.isNaN(Date.parse(n)) || typeof r != "object" || !r) return null;
	let { id: i, email: a, name: o, avatarUrl: s } = r;
	return typeof i != "string" || typeof a != "string" ? null : {
		token: t,
		expiresAt: n,
		account: {
			id: i,
			email: a,
			name: typeof o == "string" ? o : "",
			avatarUrl: typeof s == "string" && s.startsWith("https://") ? s : null
		}
	};
}
var d = class {
	texts;
	url;
	enabled;
	onResize;
	element = document.createElement("div");
	session;
	step = "idle";
	email = "";
	busy = !1;
	error = null;
	constructor(e, t, n, r) {
		this.texts = e, this.url = t, this.enabled = n, this.onResize = r, this.element.className = "account", this.session = n ? i() : null, this.render();
	}
	render() {
		let { texts: e } = this;
		if (this.step === "idle") {
			let t = this.session?.account, n = m("span", "account-name", t ? s(t) : e.anonymous), r = [f(t ?? null), n];
			if (this.enabled) {
				let n = p("text-button account-action", t ? e.signOut : e.signIn);
				n.addEventListener("click", t ? this.signOut : this.openSignIn), r.push(n);
			}
			this.element.replaceChildren(m("div", "account-row", ...r));
		} else this.renderSignIn();
		this.onResize();
	}
	renderSignIn() {
		let { texts: e } = this, t = this.step === "email", n = document.createElement("input");
		n.className = "account-input", t ? (n.type = "email", n.autocomplete = "email", n.value = this.email, n.placeholder = e.email, n.setAttribute("aria-label", e.email)) : (n.inputMode = "numeric", n.autocomplete = "one-time-code", n.maxLength = 6, n.placeholder = e.code, n.setAttribute("aria-label", e.code)), n.disabled = this.busy;
		let r = m("p", "note error", this.error === null ? "" : {
			noAccount: e.noAccount,
			wrongCode: e.wrongCode,
			notMember: e.notMember,
			tooMany: e.tooMany,
			failed: e.signInFailed
		}[this.error]);
		r.hidden = this.error === null, r.setAttribute("aria-live", "polite");
		let i = p("text-button", e.cancel);
		i.disabled = this.busy, i.addEventListener("click", this.closeSignIn);
		let a = p("account-go", t ? e.sendCode : e.signIn), o = () => {
			a.disabled = this.busy || (t ? !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(n.value.trim()) : !/^\d{6}$/.test(n.value.trim()));
		};
		o(), n.addEventListener("input", o);
		let s = () => {
			a.disabled || (t ? this.sendCode(n.value) : this.signIn(n.value));
		};
		a.addEventListener("click", s), n.addEventListener("keydown", (e) => {
			e.key !== "Enter" || e.metaKey || e.ctrlKey || (e.preventDefault(), e.stopPropagation(), s());
		}), this.element.replaceChildren(m("p", "account-title", t ? e.signInTitle : e.codeSent), n, r, m("div", "account-buttons", i, a)), this.busy || queueMicrotask(() => n.focus({ preventScroll: !0 }));
	}
	openSignIn = () => {
		this.step = "email", this.error = null, this.render();
	};
	closeSignIn = () => {
		this.step = "idle", this.error = null, this.render();
	};
	signOut = () => {
		this.session = null, o(null), this.render();
	};
	async sendCode(e) {
		this.email = e.trim(), this.busy = !0, this.error = null, this.render();
		let t = await n(this.url, this.email);
		this.busy = !1, this.error = t, t || (this.step = "code"), this.render();
	}
	async signIn(e) {
		this.busy = !0, this.error = null, this.render();
		let t = await r(this.url, this.email, e.trim());
		this.busy = !1, typeof t == "string" ? this.error = t : (this.session = t, o(t), this.step = "idle"), this.render();
	}
};
function f(e) {
	let t = m("span", "avatar");
	if (t.setAttribute("aria-hidden", "true"), !e) {
		t.classList.add("anonymous");
		let e = document.createElementNS("http://www.w3.org/2000/svg", "svg");
		e.setAttribute("viewBox", "0 0 20 20");
		let n = document.createElementNS("http://www.w3.org/2000/svg", "path");
		return n.setAttribute("d", "M10 10.5a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7ZM3.5 17.5c.8-3 3.4-4.8 6.5-4.8s5.7 1.8 6.5 4.8"), e.append(n), t.append(e), t;
	}
	if (t.textContent = c(s(e)), e.avatarUrl) {
		let n = document.createElement("img");
		n.alt = "", n.referrerPolicy = "no-referrer", n.src = e.avatarUrl, n.addEventListener("error", () => n.remove()), t.append(n);
	}
	return t;
}
function p(e, t) {
	let n = m("button", e, t);
	return n.type = "button", n;
}
function m(e, t, ...n) {
	let r = document.createElement(e);
	return t && (r.className = t), r.append(...n), r;
}
var h = "[modern-screenshot]", g = typeof window < "u", _ = g && "Worker" in window;
g && "atob" in window, g && "btoa" in window;
var v = g ? window.navigator?.userAgent : "", y = v.includes("Chrome"), b = v.includes("AppleWebKit") && !y, x = v.includes("Firefox"), ee = (e) => e && "__CONTEXT__" in e, te = (e) => e.constructor.name === "CSSFontFaceRule", ne = (e) => e.constructor.name === "CSSImportRule", re = (e) => e.constructor.name === "CSSLayerBlockRule", S = (e) => e.nodeType === 1, C = (e) => typeof e.className == "object", ie = (e) => e.tagName === "image", ae = (e) => e.tagName === "use", w = (e) => S(e) && e.style !== void 0 && !C(e), oe = (e) => e.nodeType === 8, se = (e) => e.nodeType === 3, T = (e) => e.tagName === "IMG", E = (e) => e.tagName === "VIDEO", ce = (e) => e.tagName === "CANVAS", le = (e) => e.tagName === "TEXTAREA", ue = (e) => e.tagName === "INPUT", de = (e) => e.tagName === "STYLE", fe = (e) => e.tagName === "SCRIPT", pe = (e) => e.tagName === "SELECT", me = (e) => e.tagName === "SLOT", he = (e) => e.tagName === "IFRAME", ge = (...e) => console.warn(h, ...e);
function _e(e) {
	let t = e?.createElement?.("canvas");
	return t && (t.height = t.width = 1), !!t && "toDataURL" in t && !!t.toDataURL("image/webp").includes("image/webp");
}
var D = (e) => e.startsWith("data:");
function ve(e, t) {
	if (e.match(/^[a-z]+:\/\//i)) return e;
	if (g && e.match(/^\/\//)) return window.location.protocol + e;
	if (e.match(/^[a-z]+:/i) || !g) return e;
	let n = O().implementation.createHTMLDocument(), r = n.createElement("base"), i = n.createElement("a");
	return n.head.appendChild(r), n.body.appendChild(i), t && (r.href = t), i.href = e, i.href;
}
function O(e) {
	return (e && S(e) ? e?.ownerDocument : e) ?? window.document;
}
var k = "http://www.w3.org/2000/svg";
function ye(e, t, n) {
	let r = O(n).createElementNS(k, "svg");
	return r.setAttributeNS(null, "width", e.toString()), r.setAttributeNS(null, "height", t.toString()), r.setAttributeNS(null, "viewBox", `0 0 ${e} ${t}`), r;
}
function be(e, t) {
	return new Promise((n, r) => {
		let i = new FileReader();
		i.onload = () => n(i.result), i.onerror = () => r(i.error), i.onabort = () => r(/* @__PURE__ */ Error(`Failed read blob to ${t}`)), t === "dataUrl" ? i.readAsDataURL(e) : t === "arrayBuffer" && i.readAsArrayBuffer(e);
	});
}
var xe = (e) => be(e, "dataUrl");
function A(e, t) {
	let n = O(t).createElement("img");
	return n.decoding = "sync", n.loading = "eager", n.src = e, n;
}
function j(e, t) {
	return new Promise((n) => {
		let { timeout: r, ownerDocument: i, onError: a, onWarn: o } = t ?? {}, s = typeof e == "string" ? A(e, O(i)) : e, c = null, l = null;
		function u() {
			n(s), c && clearTimeout(c), l?.();
		}
		if (r && (c = setTimeout(u, r)), E(s)) {
			let e = s.currentSrc || s.src;
			if (!e) return s.poster ? j(s.poster, t).then(n) : u();
			if (s.readyState >= 2) return u();
			let r = u, i = (t) => {
				o?.("Failed video load", e, t), a?.(t), u();
			};
			l = () => {
				s.removeEventListener("loadeddata", r), s.removeEventListener("error", i);
			}, s.addEventListener("loadeddata", r, { once: !0 }), s.addEventListener("error", i, { once: !0 });
		} else {
			let e = ie(s) ? s.href.baseVal : s.currentSrc || s.src;
			if (!e) return u();
			let t = async () => {
				if (T(s) && "decode" in s) try {
					await s.decode();
				} catch (t) {
					o?.("Failed to decode image, trying to render anyway", s.dataset.originalSrc || e, t);
				}
				u();
			}, n = (t) => {
				o?.("Failed image load", s.dataset.originalSrc || e, t), u();
			};
			if (T(s) && s.complete) return t();
			l = () => {
				s.removeEventListener("load", t), s.removeEventListener("error", n);
			}, s.addEventListener("load", t, { once: !0 }), s.addEventListener("error", n, { once: !0 });
		}
	});
}
async function Se(e, t) {
	w(e) && (T(e) || E(e) ? await j(e, t) : await Promise.all(["img", "video"].flatMap((n) => Array.from(e.querySelectorAll(n)).map((e) => j(e, t)))));
}
var Ce = /* @__PURE__ */ function() {
	let e = 0, t = () => `0000${(Math.random() * 36 ** 4 | 0).toString(36)}`.slice(-4);
	return () => (e += 1, `u${t()}${e}`);
}();
function we(e) {
	return e?.split(",").map((e) => e.trim().replace(/"|'/g, "").toLowerCase()).filter(Boolean);
}
var Te = 0;
function Ee(e) {
	let t = `${h}[#${Te}]`;
	return Te++, {
		time: (n) => e && console.time(`${t} ${n}`),
		timeEnd: (n) => e && console.timeEnd(`${t} ${n}`),
		warn: (...t) => e && ge(...t)
	};
}
function De(e) {
	return { cache: e ? "no-cache" : "force-cache" };
}
async function Oe(e, t) {
	return ee(e) ? e : ke(e, {
		...t,
		autoDestruct: !0
	});
}
async function ke(e, t) {
	let { scale: n = 1, workerUrl: r, workerNumber: i = 1 } = t || {}, a = !!t?.debug, o = t?.features ?? !0, s = e.ownerDocument ?? (g ? window.document : void 0), c = e.ownerDocument?.defaultView ?? (g ? window : void 0), l = /* @__PURE__ */ new Map(), u = {
		width: 0,
		height: 0,
		quality: 1,
		type: "image/png",
		scale: n,
		backgroundColor: null,
		style: null,
		filter: null,
		maximumCanvasSize: 0,
		timeout: 3e4,
		progress: null,
		debug: a,
		fetch: {
			requestInit: De(t?.fetch?.bypassingCache),
			placeholderImage: "data:image/png;base64,R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7",
			bypassingCache: !1,
			...t?.fetch
		},
		fetchFn: null,
		font: {},
		drawImageInterval: 100,
		workerUrl: null,
		workerNumber: i,
		onCloneEachNode: null,
		onCloneNode: null,
		onEmbedNode: null,
		onCreateForeignObjectSvg: null,
		includeStyleProperties: null,
		autoDestruct: !1,
		...t,
		__CONTEXT__: !0,
		log: Ee(a),
		node: e,
		ownerDocument: s,
		ownerWindow: c,
		dpi: n === 1 ? null : 96 * n,
		svgStyleElement: Ae(s),
		svgDefsElement: s?.createElementNS(k, "defs"),
		svgStyles: /* @__PURE__ */ new Map(),
		defaultComputedStyles: /* @__PURE__ */ new Map(),
		workers: [...Array.from({ length: _ && r && i ? i : 0 })].map(() => {
			try {
				let e = new Worker(r);
				return e.onmessage = async (e) => {
					let { url: t, result: n } = e.data;
					n ? l.get(t)?.resolve?.(n) : l.get(t)?.reject?.(/* @__PURE__ */ Error(`Error receiving message from worker: ${t}`));
				}, e.onmessageerror = (e) => {
					let { url: t } = e.data;
					l.get(t)?.reject?.(/* @__PURE__ */ Error(`Error receiving message from worker: ${t}`));
				}, e;
			} catch (e) {
				return u.log.warn("Failed to new Worker", e), null;
			}
		}).filter(Boolean),
		fontFamilies: /* @__PURE__ */ new Map(),
		fontCssTexts: /* @__PURE__ */ new Map(),
		acceptOfImage: `${[
			_e(s) && "image/webp",
			"image/svg+xml",
			"image/*",
			"*/*"
		].filter(Boolean).join(",")};q=0.8`,
		requests: l,
		drawImageCount: 0,
		tasks: [],
		features: o,
		isEnable: (e) => e === "restoreScrollPosition" ? typeof o == "boolean" ? !1 : o[e] ?? !1 : typeof o == "boolean" ? o : o[e] ?? !0,
		shadowRoots: []
	};
	u.log.time("wait until load"), await Se(e, {
		timeout: u.timeout,
		onWarn: u.log.warn
	}), u.log.timeEnd("wait until load");
	let { width: d, height: f } = je(e, u);
	return u.width = d, u.height = f, u;
}
function Ae(e) {
	if (!e) return;
	let t = e.createElement("style"), n = t.ownerDocument.createTextNode("\n.______background-clip--text {\n  background-clip: text;\n  -webkit-background-clip: text;\n}\n");
	return t.appendChild(n), t;
}
function je(e, t) {
	let { width: n, height: r } = t;
	if (S(e) && (!n || !r)) {
		let t = e.getBoundingClientRect();
		n = n || t.width || Number(e.getAttribute("width")) || 0, r = r || t.height || Number(e.getAttribute("height")) || 0;
	}
	return {
		width: n,
		height: r
	};
}
function Me(e, t) {
	if (e.ownerDocument) try {
		let t = e.toDataURL();
		if (t !== "data:,") return A(t, e.ownerDocument);
	} catch (e) {
		t.log.warn("Failed to clone canvas", e);
	}
	let n = e.cloneNode(!1), r = e.getContext("2d"), i = n.getContext("2d");
	try {
		return r && i && i.putImageData(r.getImageData(0, 0, e.width, e.height), 0, 0), n;
	} catch (e) {
		t.log.warn("Failed to clone canvas", e);
	}
	return n;
}
function Ne(e, t) {
	try {
		if (e?.contentDocument?.documentElement) return P(e.contentDocument.documentElement, t);
	} catch (e) {
		t.log.warn("Failed to clone iframe", e);
	}
	return e.cloneNode(!1);
}
function Pe(e) {
	let t = e.cloneNode(!1);
	return e.currentSrc && e.currentSrc !== e.src && (t.src = e.currentSrc, t.srcset = ""), t.loading === "lazy" && (t.loading = "eager"), t;
}
async function Fe(e, t) {
	if (e.ownerDocument && !e.currentSrc && e.poster) return A(e.poster, e.ownerDocument);
	let n = e.cloneNode(!1);
	n.crossOrigin = "anonymous", e.currentSrc && e.currentSrc !== e.src && (n.src = e.currentSrc);
	let r = n.ownerDocument;
	if (r) {
		let i = !0;
		if (await j(n, {
			onError: () => i = !1,
			onWarn: t.log.warn
		}), !i) return e.poster ? A(e.poster, e.ownerDocument) : n;
		n.currentTime = e.currentTime, await new Promise((e) => {
			n.addEventListener("seeked", e, { once: !0 });
		});
		let a = r.createElement("canvas");
		a.width = e.offsetWidth, a.height = e.offsetHeight;
		try {
			let e = a.getContext("2d");
			e && e.drawImage(n, 0, 0, a.width, a.height);
		} catch (r) {
			return t.log.warn("Failed to clone video", r), e.poster ? A(e.poster, e.ownerDocument) : n;
		}
		return Me(a, t);
	}
	return n;
}
function Ie(e, t) {
	return ce(e) ? Me(e, t) : he(e) ? Ne(e, t) : T(e) ? Pe(e) : E(e) ? Fe(e, t) : e.cloneNode(!1);
}
function Le(e) {
	let t = e.sandbox;
	if (!t) {
		let { ownerDocument: n } = e;
		try {
			n && (t = n.createElement("iframe"), t.id = `__SANDBOX__${Ce()}`, t.width = "0", t.height = "0", t.style.visibility = "hidden", t.style.position = "fixed", n.body.appendChild(t), t.srcdoc = "<!DOCTYPE html><meta charset=\"UTF-8\"><title></title><body>", e.sandbox = t);
		} catch (t) {
			e.log.warn("Failed to getSandBox", t);
		}
	}
	return t;
}
var Re = [
	"width",
	"height",
	"-webkit-text-fill-color"
], ze = ["stroke", "fill"];
function Be(e, t, n) {
	let { defaultComputedStyles: r } = n, i = e.nodeName.toLowerCase(), a = C(e) && i !== "svg", o = a ? ze.map((t) => [t, e.getAttribute(t)]).filter(([, e]) => e !== null) : [], s = [
		a && "svg",
		i,
		o.map((e, t) => `${e}=${t}`).join(","),
		t
	].filter(Boolean).join(":");
	if (r.has(s)) return r.get(s);
	let c = Le(n)?.contentWindow;
	if (!c) return /* @__PURE__ */ new Map();
	let l = c?.document, u, d;
	a ? (u = l.createElementNS(k, "svg"), d = u.ownerDocument.createElementNS(u.namespaceURI, i), o.forEach(([e, t]) => {
		d.setAttributeNS(null, e, t);
	}), u.appendChild(d)) : u = d = l.createElement(i), d.textContent = " ", l.body.appendChild(u);
	let f = c.getComputedStyle(d, t), p = /* @__PURE__ */ new Map();
	for (let e = f.length, t = 0; t < e; t++) {
		let e = f.item(t);
		Re.includes(e) || p.set(e, f.getPropertyValue(e));
	}
	return l.body.removeChild(u), r.set(s, p), p;
}
function Ve(e, t, n) {
	let r = /* @__PURE__ */ new Map(), i = [], a = /* @__PURE__ */ new Map();
	if (n) for (let e of n) o(e);
	else for (let t = e.length, n = 0; n < t; n++) o(e.item(n));
	for (let e = i.length, t = 0; t < e; t++) a.get(i[t])?.forEach((e, t) => r.set(t, e));
	function o(n) {
		let o = e.getPropertyValue(n), s = e.getPropertyPriority(n), c = n.lastIndexOf("-"), l = c > -1 ? n.substring(0, c) : void 0;
		if (l) {
			let e = a.get(l);
			e || (e = /* @__PURE__ */ new Map(), a.set(l, e)), e.set(n, [o, s]);
		}
		(t.get(n) !== o || s) && (l ? i.push(l) : r.set(n, [o, s]));
	}
	return r;
}
function He(e, t, n, r) {
	let { ownerWindow: i, includeStyleProperties: a, currentParentNodeStyle: o } = r, s = t.style, c = i.getComputedStyle(e), l = Be(e, null, r);
	o?.forEach((e, t) => {
		l.delete(t);
	});
	let u = Ve(c, l, a);
	u.delete("transition-property"), u.delete("all"), u.delete("d"), u.delete("content"), n && (u.delete("position"), u.delete("margin-top"), u.delete("margin-right"), u.delete("margin-bottom"), u.delete("margin-left"), u.delete("margin-block-start"), u.delete("margin-block-end"), u.delete("margin-inline-start"), u.delete("margin-inline-end"), u.set("box-sizing", ["border-box", ""])), u.get("background-clip")?.[0] === "text" && t.classList.add("______background-clip--text"), y && (u.has("font-kerning") || u.set("font-kerning", ["normal", ""]), (u.get("overflow-x")?.[0] === "hidden" || u.get("overflow-y")?.[0] === "hidden") && u.get("text-overflow")?.[0] === "ellipsis" && e.scrollWidth === e.clientWidth && u.set("text-overflow", ["clip", ""]));
	for (let e = s.length, t = 0; t < e; t++) s.removeProperty(s.item(t));
	return u.forEach(([e, t], n) => {
		s.setProperty(n, e, t);
	}), u;
}
function Ue(e, t) {
	(le(e) || ue(e) || pe(e)) && t.setAttribute("value", e.value);
}
var We = ["::before", "::after"], Ge = [
	"::-webkit-scrollbar",
	"::-webkit-scrollbar-button",
	"::-webkit-scrollbar-thumb",
	"::-webkit-scrollbar-track",
	"::-webkit-scrollbar-track-piece",
	"::-webkit-scrollbar-corner",
	"::-webkit-resizer"
];
function Ke(e, t, n, r, i) {
	let { ownerWindow: a, svgStyleElement: o, svgStyles: s, currentNodeStyle: c } = r;
	if (!o || !a) return;
	function l(n) {
		let o = a.getComputedStyle(e, n), l = o.getPropertyValue("content");
		if (!l || l === "none") return;
		i?.(l), l = l.replace(/(')|(")|(counter\(.+\))/g, "");
		let u = [Ce()], d = Be(e, n, r);
		c?.forEach((e, t) => {
			d.delete(t);
		});
		let f = Ve(o, d, r.includeStyleProperties);
		f.delete("content"), f.delete("-webkit-locale"), f.get("background-clip")?.[0] === "text" && t.classList.add("______background-clip--text");
		let p = [`content: '${l}';`];
		if (f.forEach(([e, t], n) => {
			p.push(`${n}: ${e}${t ? " !important" : ""};`);
		}), p.length === 1) return;
		try {
			t.className = [t.className, ...u].join(" ");
		} catch (e) {
			r.log.warn("Failed to copyPseudoClass", e);
			return;
		}
		let m = p.join("\n  "), h = s.get(m);
		h || (h = [], s.set(m, h)), h.push(`.${u[0]}${n}`);
	}
	We.forEach(l), n && Ge.forEach(l);
}
var qe = /* @__PURE__ */ new Set(["symbol"]);
async function M(e, t, n, r, i) {
	if (S(n) && (de(n) || fe(n)) || r.filter && !r.filter(n)) return;
	r.currentParentNodeStyle = qe.has(t.nodeName) || qe.has(n.nodeName) ? void 0 : r.currentNodeStyle;
	let a = await P(n, r, !1, i);
	r.isEnable("restoreScrollPosition") && Je(e, a), t.appendChild(a);
}
async function N(e, t, n, r) {
	let i = e.firstChild;
	S(e) && e.shadowRoot && (i = e.shadowRoot?.firstChild, n.shadowRoots.push(e.shadowRoot));
	for (let a = i; a; a = a.nextSibling) if (!oe(a)) {
		if (S(a) && me(a) && typeof a.assignedNodes == "function") {
			let i = a.assignedNodes();
			for (let a = 0; a < i.length; a++) await M(e, t, i[a], n, r);
		} else await M(e, t, a, n, r);
	}
}
function Je(e, t) {
	if (!w(e) || !w(t)) return;
	let { scrollTop: n, scrollLeft: r } = e;
	if (!n && !r) return;
	let { transform: i } = t.style, a = new DOMMatrix(i), { a: o, b: s, c, d: l } = a;
	a.a = 1, a.b = 0, a.c = 0, a.d = 1, a.translateSelf(-r, -n), a.a = o, a.b = s, a.c = c, a.d = l, t.style.transform = a.toString();
}
function Ye(e, t) {
	let { backgroundColor: n, width: r, height: i, style: a } = t, o = e.style;
	if (n && o.setProperty("background-color", n, "important"), r && o.setProperty("width", `${r}px`, "important"), i && o.setProperty("height", `${i}px`, "important"), a) for (let e in a) o[e] = a[e];
}
var Xe = /^[\w-:]+$/;
async function P(e, t, n = !1, r) {
	let { ownerDocument: i, ownerWindow: a, fontFamilies: o, onCloneEachNode: s } = t;
	if (i && se(e)) return r && /\S/.test(e.data) && r(e.data), i.createTextNode(e.data);
	if (i && a && S(e) && (w(e) || C(e))) {
		let r = await Ie(e, t);
		if (t.isEnable("removeAbnormalAttributes")) {
			let e = r.getAttributeNames();
			for (let t = e.length, n = 0; n < t; n++) {
				let t = e[n];
				Xe.test(t) || r.removeAttribute(t);
			}
		}
		let i = t.currentNodeStyle = He(e, r, n, t);
		n && Ye(r, t);
		let a = !1;
		if (t.isEnable("copyScrollbar")) {
			let t = [i.get("overflow-x")?.[0], i.get("overflow-y")?.[0]];
			a = t.includes("scroll") || (t.includes("auto") || t.includes("overlay")) && (e.scrollHeight > e.clientHeight || e.scrollWidth > e.clientWidth);
		}
		let c = i.get("text-transform")?.[0], l = we(i.get("font-family")?.[0]), u = l ? (e) => {
			c === "uppercase" ? e = e.toUpperCase() : c === "lowercase" ? e = e.toLowerCase() : c === "capitalize" && (e = e[0].toUpperCase() + e.substring(1)), l.forEach((t) => {
				let n = o.get(t);
				n || o.set(t, n = /* @__PURE__ */ new Set()), e.split("").forEach((e) => n.add(e));
			});
		} : void 0;
		return Ke(e, r, a, t, u), Ue(e, r), E(e) || await N(e, r, t, u), await s?.(r), r;
	}
	let c = e.cloneNode(!1);
	return await N(e, c, t), await s?.(c), c;
}
function Ze(e) {
	if (e.ownerDocument = void 0, e.ownerWindow = void 0, e.svgStyleElement = void 0, e.svgDefsElement = void 0, e.svgStyles.clear(), e.defaultComputedStyles.clear(), e.sandbox) {
		try {
			e.sandbox.remove();
		} catch (t) {
			e.log.warn("Failed to destroyContext", t);
		}
		e.sandbox = void 0;
	}
	e.workers = [], e.fontFamilies.clear(), e.fontCssTexts.clear(), e.requests.clear(), e.tasks = [], e.shadowRoots = [];
}
function Qe(e) {
	let { url: t, timeout: n, responseType: r, ...i } = e, a = new AbortController(), o = n ? setTimeout(() => a.abort(), n) : void 0;
	return fetch(t, {
		signal: a.signal,
		...i
	}).then((e) => {
		if (!e.ok) throw Error("Failed fetch, not 2xx response", { cause: e });
		switch (r) {
			case "arrayBuffer": return e.arrayBuffer();
			case "dataUrl": return e.blob().then(xe);
			default: return e.text();
		}
	}).finally(() => clearTimeout(o));
}
function F(e, t) {
	let { url: n, requestType: r = "text", responseType: i = "text", imageDom: a } = t, o = n, { timeout: s, acceptOfImage: c, requests: l, fetchFn: u, fetch: { requestInit: d, bypassingCache: f, placeholderImage: p }, font: m, workers: h, fontFamilies: g } = e;
	r === "image" && (b || x) && e.drawImageCount++;
	let _ = l.get(n);
	if (!_) {
		f && f instanceof RegExp && f.test(o) && (o += (/\?/.test(o) ? "&" : "?") + (/* @__PURE__ */ new Date()).getTime());
		let t = r.startsWith("font") && m && m.minify, v = /* @__PURE__ */ new Set();
		t && r.split(";")[1].split(",").forEach((e) => {
			g.has(e) && g.get(e).forEach((e) => v.add(e));
		});
		let y = t && v.size, x = {
			url: o,
			timeout: s,
			responseType: y ? "arrayBuffer" : i,
			headers: r === "image" ? { accept: c } : void 0,
			...d
		};
		_ = {
			type: r,
			resolve: void 0,
			reject: void 0,
			response: null
		}, _.response = (async () => {
			if (u && r === "image") {
				let e = await u(n);
				if (e) return e;
			}
			return !b && n.startsWith("http") && h.length ? new Promise((e, t) => {
				h[l.size & h.length - 1].postMessage({
					rawUrl: n,
					...x
				}), _.resolve = e, _.reject = t;
			}) : Qe(x);
		})().catch((t) => {
			if (l.delete(n), r === "image" && p) return e.log.warn("Failed to fetch image base64, trying to use placeholder image", o), typeof p == "string" ? p : p(a);
			throw t;
		}), l.set(n, _);
	}
	return _.response;
}
async function $e(e, t, n, r) {
	if (!et(e)) return e;
	for (let [i, a] of tt(e, t)) try {
		let t = await F(n, {
			url: a,
			requestType: r ? "image" : "text",
			responseType: "dataUrl"
		});
		e = e.replace(nt(i), `$1${t}$3`);
	} catch (e) {
		n.log.warn("Failed to fetch css data url", i, e);
	}
	return e;
}
function et(e) {
	return /url\((['"]?)([^'"]+?)\1\)/.test(e);
}
var I = /url\((['"]?)([^'"]+?)\1\)/g;
function tt(e, t) {
	let n = [];
	return e.replace(I, (e, r, i) => (n.push([i, ve(i, t)]), e)), n.filter(([e]) => !D(e));
}
function nt(e) {
	let t = e.replace(/([.*+?^${}()|\[\]\/\\])/g, "\\$1");
	return RegExp(`(url\\(['"]?)(${t})(['"]?\\))`, "g");
}
var rt = [
	"background-image",
	"border-image-source",
	"-webkit-border-image",
	"-webkit-mask-image",
	"list-style-image"
];
function it(e, t) {
	return rt.map((n) => {
		let r = e.getPropertyValue(n);
		return !r || r === "none" ? null : ((b || x) && t.drawImageCount++, $e(r, null, t, !0).then((t) => {
			t && r !== t && e.setProperty(n, t, e.getPropertyPriority(n));
		}));
	}).filter(Boolean);
}
function at(e, t) {
	if (T(e)) {
		let n = e.currentSrc || e.src;
		if (!D(n)) return [F(t, {
			url: n,
			imageDom: e,
			requestType: "image",
			responseType: "dataUrl"
		}).then((t) => {
			t && (e.srcset = "", e.dataset.originalSrc = n, e.src = t || "");
		})];
		(b || x) && t.drawImageCount++;
	} else if (C(e) && !D(e.href.baseVal)) {
		let n = e.href.baseVal;
		return [F(t, {
			url: n,
			imageDom: e,
			requestType: "image",
			responseType: "dataUrl"
		}).then((t) => {
			t && (e.dataset.originalSrc = n, e.href.baseVal = t || "");
		})];
	}
	return [];
}
function ot(e, t) {
	let { ownerDocument: n, svgDefsElement: r } = t, i = e.getAttribute("href") ?? e.getAttribute("xlink:href");
	if (!i) return [];
	let [a, o] = i.split("#");
	if (o) {
		let i = `#${o}`, s = t.shadowRoots.reduce((e, t) => e ?? t.querySelector(`svg ${i}`), n?.querySelector(`svg ${i}`));
		if (a && e.setAttribute("href", i), r?.querySelector(i)) return [];
		if (s) return r?.appendChild(s.cloneNode(!0)), [];
		if (a) return [F(t, {
			url: a,
			responseType: "text"
		}).then((e) => {
			r?.insertAdjacentHTML("beforeend", e);
		})];
	}
	return [];
}
function L(e, t) {
	let { tasks: n } = t;
	S(e) && ((T(e) || ie(e)) && n.push(...at(e, t)), ae(e) && n.push(...ot(e, t))), w(e) && n.push(...it(e.style, t)), e.childNodes.forEach((e) => {
		L(e, t);
	});
}
async function st(e, t) {
	let { ownerDocument: n, svgStyleElement: r, fontFamilies: i, fontCssTexts: a, tasks: o, font: s } = t;
	if (n && r && i.size) {
		if (s && s.cssText) {
			let e = z(s.cssText, t);
			r.appendChild(n.createTextNode(`${e}
`));
		} else {
			let e = Array.from(n.styleSheets).filter((e) => {
				try {
					return "cssRules" in e && !!e.cssRules.length;
				} catch (n) {
					return t.log.warn(`Error while reading CSS rules from ${e.href}`, n), !1;
				}
			}), s = n.implementation.createHTMLDocument(""), c = s.createElement("style");
			s.head.appendChild(c);
			let l = c.sheet;
			await Promise.all(e.flatMap((e) => Array.from(e.cssRules).map(async (e) => {
				if (ne(e)) {
					let n = e.href, r = "";
					try {
						r = await F(t, {
							url: n,
							requestType: "text",
							responseType: "text"
						});
					} catch (e) {
						t.log.warn(`Error fetch remote css import from ${n}`, e);
					}
					let i = r.replace(I, (e, t, r) => e.replace(r, ve(r, n)));
					for (let e of lt(i)) try {
						l.insertRule(e, l.cssRules.length);
					} catch (n) {
						t.log.warn("Error inserting rule from remote css import", {
							rule: e,
							error: n
						});
					}
				}
			}))), l.cssRules.length && e.push(l);
			let u = [];
			e.forEach((e) => {
				B(e.cssRules, u);
			}), u.filter((e) => te(e) && et(e.style.getPropertyValue("src")) && we(e.style.getPropertyValue("font-family"))?.some((e) => i.has(e))).forEach((e) => {
				let i = e, s = a.get(i.cssText);
				s ? r.appendChild(n.createTextNode(`${s}
`)) : o.push($e(i.cssText, i.parentStyleSheet ? i.parentStyleSheet.href : null, t).then((e) => {
					e = z(e, t), a.set(i.cssText, e), r.appendChild(n.createTextNode(`${e}
`));
				}));
			});
		}
	}
}
var ct = /(\/\*[\s\S]*?\*\/)/g, R = /((@.*?keyframes [\s\S]*?){([\s\S]*?}\s*?)})/gi;
function lt(e) {
	if (e == null) return [];
	let t = [], n = e.replace(ct, "");
	for (;;) {
		let e = R.exec(n);
		if (!e) break;
		t.push(e[0]);
	}
	n = n.replace(R, "");
	let r = /@import[\s\S]*?url\([^)]*\)[\s\S]*?;/gi, i = /* @__PURE__ */ RegExp("((\\s*?(?:\\/\\*[\\s\\S]*?\\*\\/)?\\s*?@media[\\s\\S]*?){([\\s\\S]*?)}\\s*?})|(([\\s\\S]*?){([\\s\\S]*?)})", "gi");
	for (;;) {
		let e = r.exec(n);
		if (e) i.lastIndex = r.lastIndex;
		else if (e = i.exec(n), e) r.lastIndex = i.lastIndex;
		else break;
		t.push(e[0]);
	}
	return t;
}
var ut = /url\([^)]+\)\s*format\((["']?)([^"']+)\1\)/g, dt = /src:\s*(?:url\([^)]+\)\s*format\([^)]+\)[,;]\s*)+/g;
function z(e, t) {
	let { font: n } = t, r = n ? n?.preferredFormat : void 0;
	return r ? e.replace(dt, (e) => {
		for (;;) {
			let [t, , n] = ut.exec(e) || [];
			if (!n) return "";
			if (n === r) return `src: ${t};`;
		}
	}) : e;
}
function B(e, t = []) {
	for (let n of Array.from(e)) re(n) ? t.push(...B(n.cssRules)) : "cssRules" in n ? B(n.cssRules, t) : t.push(n);
	return t;
}
var ft = /\bx?link:?href\s*=\s*["'](?!data:)[^"']+["']/i;
function pt(e) {
	return ft.test(e.innerHTML);
}
async function mt(e, t) {
	let n = await Oe(e, t);
	if (S(n.node) && C(n.node) && !pt(n.node)) return n.node;
	let { ownerDocument: r, log: i, tasks: a, svgStyleElement: o, svgDefsElement: s, svgStyles: c, font: l, progress: u, autoDestruct: d, onCloneNode: f, onEmbedNode: p, onCreateForeignObjectSvg: m } = n;
	i.time("clone node");
	let h = await P(n.node, n, !0);
	if (o && r) {
		let e = "";
		c.forEach((t, n) => {
			e += `${t.join(",\n")} {
  ${n}
}
`;
		}), o.appendChild(r.createTextNode(e));
	}
	i.timeEnd("clone node"), await f?.(h), l !== !1 && S(h) && (i.time("embed web font"), await st(h, n), i.timeEnd("embed web font")), i.time("embed node"), L(h, n);
	let g = a.length, _ = 0, v = async () => {
		for (;;) {
			let e = a.pop();
			if (!e) break;
			try {
				await e;
			} catch (e) {
				n.log.warn("Failed to run task", e);
			}
			u?.(++_, g);
		}
	};
	u?.(_, g), await Promise.all([...Array.from({ length: 4 })].map(v)), i.timeEnd("embed node"), await p?.(h);
	let y = ht(h, n);
	return s && y.insertBefore(s, y.children[0]), o && y.insertBefore(o, y.children[0]), d && Ze(n), await m?.(y), y;
}
function ht(e, t) {
	let { width: n, height: r } = t, i = ye(n, r, e.ownerDocument), a = i.ownerDocument.createElementNS(i.namespaceURI, "foreignObject");
	return a.setAttributeNS(null, "x", "0%"), a.setAttributeNS(null, "y", "0%"), a.setAttributeNS(null, "width", "100%"), a.setAttributeNS(null, "height", "100%"), a.append(e), i.appendChild(a), i;
}
// src/capture.ts
async function gt(e) {
	return e instanceof ImageBitmap ? e : createImageBitmap(e);
}
async function _t(e) {
	let t = Math.min(window.devicePixelRatio || 1, 2), n = window.innerWidth, r = window.innerHeight, i = Ct(document.documentElement), a = document.body.getBoundingClientRect(), { scrollX: o, scrollY: s } = window, { scrollWidth: c, scrollHeight: l } = document.documentElement, u = xt(), d = await ke(document.body, {
		scale: t,
		backgroundColor: i,
		style: { margin: `${a.top + s}px 0 0 ${a.left + o}px` },
		filter: (t) => t !== e && t.nodeName !== "NOSCRIPT",
		features: { restoreScrollPosition: !0 },
		onCloneNode: (e) => {
			if (e instanceof HTMLElement) for (let t of e.querySelectorAll(`[${V}]`)) {
				let [e = 0, n = 0] = (t.getAttribute(V) ?? "").split(" ").map(Number);
				t.removeAttribute(V), t.style.position = "relative";
				for (let e of St) t.style.removeProperty(e);
				t.style.inset = `${n}px auto auto ${e}px`;
			}
		}
	}).catch((e) => {
		throw H(u), e;
	});
	try {
		let e = await mt(d).finally(() => H(u)), a = e.querySelector("foreignObject"), f = a?.firstElementChild;
		if (!a || !f) throw Error("The page could not be cloned.");
		let p = document.createElement("div");
		p.style.cssText = `display: flow-root; position: relative; width: ${c}px; height: ${l}px; margin: ${-s}px 0 0 ${-o}px`, p.append(f), a.append(p), e.setAttribute("width", `${n}`), e.setAttribute("height", `${r}`), e.setAttribute("viewBox", `0 0 ${n} ${r}`);
		let m = await bt(e), h = document.createElement("canvas");
		h.width = Math.round(n * t), h.height = Math.round(r * t);
		let g = h.getContext("2d");
		if (!g) throw Error("There is no 2D canvas.");
		let _ = () => {
			g.fillStyle = i, g.fillRect(0, 0, h.width, h.height), g.drawImage(m, 0, 0, h.width, h.height);
		};
		_();
		for (let e = 0; e < Math.min(d.drawImageCount, vt); e++) await new Promise((e) => setTimeout(e, yt)), _();
		return await createImageBitmap(h);
	} finally {
		Ze(d);
	}
}
var vt = 3, yt = 100;
async function bt(e) {
	let t = new XMLSerializer().serializeToString(e).replace(/[\u0000-\u0008\v\f\u000E-\u001F\uD800-\uDFFF\uFFFE\uFFFF]/gu, ""), n = new Image();
	return n.decoding = "sync", await new Promise((e, r) => {
		n.onload = () => e(), n.onerror = () => r(/* @__PURE__ */ Error("The screenshot could not be drawn.")), n.src = `data:image/svg+xml;charset=utf-8,${encodeURIComponent(t)}`;
	}), n;
}
var V = "data-smileyface-feedback-stuck";
function xt() {
	let e = [...document.body.querySelectorAll("*")].filter((e) => e instanceof HTMLElement && getComputedStyle(e).position === "sticky");
	if (e.length === 0) return [];
	let t = e.map((e) => e.getBoundingClientRect()), n = e.map((e) => e.getAttribute("style"));
	for (let t of e) t.style.setProperty("position", "static", "important");
	let r = e.map((e) => e.getBoundingClientRect());
	return e.forEach((e, t) => {
		let r = n[t];
		r == null ? e.removeAttribute("style") : e.setAttribute("style", r);
	}), e.filter((e, n) => {
		let i = t[n].left - r[n].left, a = t[n].top - r[n].top;
		return i === 0 && a === 0 ? !1 : (e.setAttribute(V, `${i} ${a}`), !0);
	});
}
var St = [
	"inset-block",
	"inset-block-start",
	"inset-block-end",
	"inset-inline",
	"inset-inline-start",
	"inset-inline-end"
];
function H(e) {
	for (let t of e) t.removeAttribute(V);
}
function Ct(e) {
	for (let t of [e, document.body]) {
		let e = getComputedStyle(t).backgroundColor;
		if (e && e !== "transparent" && e !== "rgba(0, 0, 0, 0)") return e;
	}
	return getComputedStyle(e).colorScheme.includes("dark") && window.matchMedia("(prefers-color-scheme: dark)").matches ? "#121212" : "#ffffff";
}
// src/dictation.ts
var wt = /* @__PURE__ */ new Set([
	"not-allowed",
	"service-not-allowed",
	"audio-capture",
	"network",
	"language-not-supported"
]), Tt = class {
	onChange;
	listening = !1;
	unavailable = !1;
	recognition = null;
	constructor(e) {
		this.onChange = e;
	}
	start(e, t, n) {
		if (this.recognition) return;
		let r = globalThis, i = r.SpeechRecognition ?? r.webkitSpeechRecognition;
		if (!i) {
			this.set({ unavailable: !0 });
			return;
		}
		let a = e.trimEnd(), o = new i();
		this.recognition = o, o.continuous = !0, o.interimResults = !0, o.lang = t, o.onstart = () => this.set({
			listening: !0,
			unavailable: !1
		}), o.onresult = ({ results: e }) => {
			let t = Array.from(e, (e) => e[0]?.transcript.trim() ?? "").filter(Boolean).join(" ");
			n([a, t].filter(Boolean).join(" "));
		}, o.onerror = ({ error: e }) => {
			wt.has(e) && (this.unavailable = !0);
		}, o.onend = () => {
			this.recognition === o && (this.recognition = null), this.set({ listening: !1 });
		};
		try {
			o.start();
		} catch {
			this.recognition = null, this.set({
				listening: !1,
				unavailable: !0
			});
		}
	}
	stop() {
		this.recognition?.stop();
	}
	dispose() {
		let e = this.recognition;
		this.recognition = null, e && (e.onresult = e.onend = e.onerror = e.onstart = null, e.abort());
	}
	set(e) {
		this.listening = e.listening ?? this.listening, this.unavailable = e.unavailable ?? this.unavailable, this.onChange();
	}
}, Et = [
	"#EF4444",
	"#FFC93C",
	"#3B82F6",
	"#FFFFFF",
	"#141414"
], Dt = class {
	strokes = [];
	get isEmpty() {
		return this.strokes.length === 0;
	}
	start(e, t, n) {
		this.strokes.push({
			color: n,
			points: [[e, t]]
		});
	}
	extend(e, t) {
		this.strokes.at(-1)?.points.push([e, t]);
	}
	undo() {
		this.strokes.pop();
	}
};
function Ot(e, t, n, r) {
	let i = Math.min(n, r) * .016;
	e.lineWidth = i, e.lineCap = "round", e.lineJoin = "round";
	for (let a of t) {
		let t = a.points.map(([e, t]) => [e * n, t * r]), [o] = t, s = t.at(-1);
		if (o && s) {
			if (e.strokeStyle = a.color, e.fillStyle = a.color, e.beginPath(), t.length === 1) e.arc(o[0], o[1], i / 2, 0, 2 * Math.PI), e.fill();
			else {
				e.moveTo(o[0], o[1]);
				for (let n = 1; n < t.length - 1; n++) {
					let [r, i] = t[n], [a, o] = t[n + 1];
					e.quadraticCurveTo(r, i, (r + a) / 2, (i + o) / 2);
				}
				e.lineTo(s[0], s[1]), e.stroke();
			}
		}
	}
}
function kt(e, t) {
	let n = document.createElement("canvas");
	n.width = e.width, n.height = e.height;
	let r = n.getContext("2d");
	return r ? (r.drawImage(e, 0, 0), Ot(r, t, n.width, n.height), new Promise((e, t) => n.toBlob((n) => n ? e(n) : t(/* @__PURE__ */ Error("The screenshot could not be encoded.")), "image/png"))) : Promise.reject(/* @__PURE__ */ Error("There is no 2D canvas."));
}
// src/dialog.ts
var At = 760, jt = 340, Mt = 24, Nt = [3, 6], Pt = 320, Ft = "cubic-bezier(0.33, 1, 0.68, 1)", It = class {
	options;
	dialog = U("dialog", "dialog");
	barrier = U("div", "barrier");
	card = U("div", "card");
	back = U("div", "back");
	header = U("header", "header");
	closeButton = U("button", "close");
	body = U("div", "body");
	frame = U("div", "frame");
	shot = U("canvas", "shot");
	overlay = U("div", "overlay");
	ink = U("canvas", "ink");
	hint = U("div", "hint");
	edge = U("div", "edge");
	tools = U("div", "tools");
	inkButtons;
	undoButton = U("button", "text-button");
	composer = U("div", "composer");
	field = U("div", "field");
	note = U("p", "note");
	textarea = U("textarea", "");
	mic = U("button", "mic");
	footer = U("footer", "footer");
	cancelButton = U("button", "text-button cancel");
	sendButton = U("button", "send");
	sendLabel = U("span", "");
	mac = /Mac|iPhone|iPad|iPod/.test(navigator.platform || navigator.userAgent);
	drawing = new Dt();
	dictation = new Tt(() => this.render());
	color = Et[0];
	sending = !1;
	failed = !1;
	closing = !1;
	disposed = !1;
	animations = [];
	constructor(e) {
		this.options = e;
		let { texts: t, screenshot: n } = e, r = U("h2", "title", t.title);
		r.id = "title", this.dialog.setAttribute("aria-labelledby", r.id), this.closeButton.setAttribute("aria-label", t.close), this.closeButton.append(W("0 0 14 14", ["path", { d: "M0 0L14 14M14 0L0 14" }])), this.header.append(r, this.closeButton), this.shot.width = n.width, this.shot.height = n.height, this.shot.getContext("2d")?.drawImage(n, 0, 0), this.shot.setAttribute("aria-hidden", "true"), this.hint.append(U("span", "", t.hint)), this.overlay.append(this.ink, this.hint), this.frame.append(this.shot, this.overlay, this.edge), this.inkButtons = Et.map((e) => {
			let t = U("button", "ink-button", U("span", ""));
			return t.style.setProperty("--ink", e), t.setAttribute("aria-label", e), t.addEventListener("click", () => {
				this.color = e, this.render();
			}), [t, e];
		}), this.undoButton.textContent = t.undo, this.tools.append(...this.inkButtons.map(([e]) => e), U("span", "divider"), this.undoButton);
		let i = U("div", "column", this.frame, this.tools);
		this.note.setAttribute("aria-live", "polite"), this.textarea.placeholder = t.message, this.textarea.setAttribute("aria-label", t.message), this.textarea.autocapitalize = "sentences", this.field.append(this.textarea, U("div", "field-bar", this.note, this.mic)), this.composer.append(e.account, this.field), this.body.append(i, this.composer);
		let a = U("span", "keys", ...(this.mac ? ["⌘", "Return"] : ["Ctrl", "Enter"]).map((e) => U("kbd", "", e)));
		a.setAttribute("aria-hidden", "true"), this.cancelButton.textContent = t.cancel, this.sendButton.append(this.sendLabel), this.footer.append(a, U("span", "spacer"), this.cancelButton, this.sendButton), this.card.append(this.back, this.header, this.body, this.footer), this.dialog.append(this.barrier, this.card);
		for (let e of this.dialog.querySelectorAll("button")) e.type = "button";
		this.closeButton.addEventListener("click", this.dismiss), this.cancelButton.addEventListener("click", this.dismiss), this.barrier.addEventListener("click", this.dismiss), this.sendButton.addEventListener("click", () => void this.send()), this.undoButton.addEventListener("click", () => {
			this.drawing.undo(), this.render();
		}), this.mic.addEventListener("click", this.dictate), this.textarea.addEventListener("input", () => this.render()), this.ink.addEventListener("pointerdown", this.onInkDown), this.ink.addEventListener("pointermove", this.onInkMove), this.dialog.addEventListener("keydown", this.onKeyDown), this.dialog.addEventListener("cancel", (e) => {
			e.preventDefault(), this.dismiss();
		}), this.dialog.addEventListener("close", () => this.dispose()), window.addEventListener("resize", this.layout), e.root.append(this.dialog), this.dialog.showModal(), this.render(), this.transition(!0).then(() => {
			!this.closing && !Lt() && this.textarea.focus({ preventScroll: !0 });
		});
	}
	relayout() {
		this.layout();
	}
	dispose() {
		if (!this.disposed) {
			this.disposed = !0, this.dictation.dispose(), window.removeEventListener("resize", this.layout);
			for (let e of this.animations) e.cancel();
			this.dialog.open && this.dialog.close(), this.dialog.remove(), this.options.screenshot.close(), this.options.onClosed();
		}
	}
	get canSend() {
		return !this.sending && !this.dictation.listening && this.textarea.value.trim() !== "";
	}
	dismiss = () => {
		this.sending || this.close();
	};
	async close() {
		this.closing || (this.closing = !0, this.dictation.dispose(), await this.transition(!1), this.dispose());
	}
	async send() {
		if (!this.canSend) return;
		this.sending = !0, this.failed = !1, this.render();
		let e = this.textarea.value.trim(), t = await kt(this.options.screenshot, this.drawing.strokes).then((t) => this.options.send(e, t)).catch(() => !1);
		this.disposed || (t ? await this.close() : (this.sending = !1, this.failed = !0, this.render()));
	}
	dictate = () => {
		this.dictation.listening ? this.dictation.stop() : this.dictation.start(this.textarea.value, this.options.lang, (e) => {
			this.textarea.value = e, this.textarea.setSelectionRange(e.length, e.length), this.render();
		});
	};
	onKeyDown = (e) => {
		e.key === "Enter" && (this.mac ? e.metaKey : e.ctrlKey) && (e.preventDefault(), this.send());
	};
	pointOf(e) {
		let t = this.ink.getBoundingClientRect();
		return [(e.clientX - t.left) / t.width, (e.clientY - t.top) / t.height];
	}
	onInkDown = (e) => {
		this.sending || this.closing || e.button !== 0 || (this.ink.setPointerCapture(e.pointerId), this.drawing.start(...this.pointOf(e), this.color), this.render());
	};
	onInkMove = (e) => {
		if (!this.ink.hasPointerCapture(e.pointerId)) return;
		let t = e.getCoalescedEvents?.() ?? [];
		for (let n of t.length > 0 ? t : [e]) this.drawing.extend(...this.pointOf(n));
		this.paintInk();
	};
	render() {
		if (this.disposed) return;
		let { texts: e } = this.options, { sending: t } = this, { listening: n, unavailable: r } = this.dictation;
		this.closeButton.disabled = this.cancelButton.disabled = t;
		for (let [e, n] of this.inkButtons) e.disabled = t, e.setAttribute("aria-pressed", String(n === this.color));
		this.undoButton.disabled = t || this.drawing.isEmpty, this.ink.classList.toggle("enabled", !t), this.hint.classList.toggle("hidden", !this.drawing.isEmpty), this.textarea.readOnly = t, this.mic.disabled = t, this.mic.classList.toggle("listening", n), this.mic.setAttribute("aria-label", n ? e.stopDictating : e.dictate), this.mic.replaceChildren(n ? W("0 0 20 20", ["rect", {
			x: "5",
			y: "5",
			width: "10",
			height: "10",
			rx: "2",
			fill: "currentColor",
			stroke: "none"
		}]) : W("0 0 20 20", ["rect", {
			x: "7",
			y: "1.6",
			width: "6",
			height: "10",
			rx: "3"
		}], ["path", { d: "M16 9.8A6 5 0 0 1 4 9.8M10 14.8V18.4" }]));
		let i = this.failed ? e.failed : n ? e.listening : r ? e.speechUnavailable : "";
		this.note.textContent = i, this.note.hidden = i === "", this.note.classList.toggle("error", this.failed), this.sendButton.disabled = !this.canSend, this.sendLabel.textContent = t ? e.sending : e.send, this.layout();
	}
	layout = () => {
		if (this.disposed) return;
		let e = getComputedStyle(this.card), t = getComputedStyle(this.dialog), n = this.card.clientWidth - parseFloat(e.paddingLeft) - parseFloat(e.paddingRight), r = n >= At;
		this.body.classList.toggle("wide", r), r ? this.fill() : this.grow(Nt);
		let i = Math.min(760, this.dialog.clientHeight - parseFloat(t.paddingTop) - parseFloat(t.paddingBottom)) - parseFloat(e.paddingTop) - parseFloat(e.paddingBottom) - this.header.offsetHeight - this.footer.offsetHeight - 32 - this.tools.offsetHeight - 14, a = r ? {
			width: n - Mt - jt,
			height: i
		} : {
			width: n,
			height: i - 14 - this.composer.offsetHeight
		}, { width: o, height: s } = this.options.screenshot, c = Math.max(0, Math.min(a.width, a.height * o / s));
		this.frame.style.width = `${c}px`, this.frame.style.height = `${c * s / o}px`;
		let l = this.options.account.offsetHeight + 12;
		this.field.style.height = r ? `${Math.max(200, c * s / o - l)}px` : "", this.paintInk();
	};
	fill() {
		this.textarea.style.height = "", this.textarea.style.overflowY = "auto";
	}
	grow([e, t]) {
		let n = parseFloat(getComputedStyle(this.textarea).lineHeight);
		this.textarea.style.height = "0";
		let r = this.textarea.scrollHeight;
		this.textarea.style.height = `${Math.min(t * n, Math.max(e * n, r))}px`, this.textarea.style.overflowY = r > t * n ? "auto" : "hidden";
	}
	paintInk() {
		let e = window.devicePixelRatio || 1, t = Math.round(this.frame.clientWidth * e), n = Math.round(this.frame.clientHeight * e);
		(this.ink.width !== t || this.ink.height !== n) && (this.ink.width = t, this.ink.height = n);
		let r = this.ink.getContext("2d");
		r && (r.clearRect(0, 0, t, n), Ot(r, this.drawing.strokes, t, n));
	}
	async transition(e) {
		for (let e of this.animations) e.cancel();
		let t = this.frame.getBoundingClientRect(), n = this.options.origin();
		if (t.width === 0 || t.height === 0) return;
		let r = n.width / t.width, i = `translate(${n.left - t.left}px, ${n.top - t.top}px) scale(${r}, ${n.height / t.height})`, a = {
			duration: window.matchMedia("(prefers-reduced-motion: reduce)").matches ? 0 : Pt,
			easing: Ft,
			fill: "both",
			direction: e ? "normal" : "reverse"
		}, o = [{ opacity: 0 }, { opacity: 1 }], s = [{
			opacity: 0,
			transform: "translateY(4%)"
		}, {
			opacity: 1,
			transform: "none"
		}];
		this.animations = [
			this.barrier.animate(o, {
				...a,
				easing: "ease"
			}),
			this.back.animate(o, a),
			this.overlay.animate(o, a),
			this.edge.animate(o, a),
			...[
				this.header,
				this.tools,
				this.composer,
				this.footer
			].map((e) => e.animate(s, a)),
			this.frame.animate([{
				transform: i,
				borderRadius: `${40 / r}px`,
				boxShadow: "0 4px 16px transparent"
			}, {
				transform: "none",
				borderRadius: "16px",
				boxShadow: "0 4px 16px var(--frame-shadow)"
			}], a)
		], await Promise.all(this.animations.map((e) => e.finished)).catch(() => void 0);
	}
};
function U(e, t, ...n) {
	let r = document.createElement(e);
	return t && (r.className = t), r.append(...n), r;
}
function W(e, ...t) {
	let n = "http://www.w3.org/2000/svg", r = document.createElementNS(n, "svg");
	for (let [t, n] of Object.entries({
		viewBox: e,
		fill: "none",
		stroke: "currentColor",
		"stroke-width": "2",
		"stroke-linecap": "round",
		"aria-hidden": "true"
	})) r.setAttribute(t, n);
	for (let [e, i] of t) {
		let t = document.createElementNS(n, e);
		for (let [e, n] of Object.entries(i)) t.setAttribute(e, n);
		r.append(t);
	}
	return r;
}
function Lt() {
	return window.matchMedia("(hover: none) and (pointer: coarse)").matches;
}
// src/feedback.css?inline
var G = ":host{all:initial;--background:#fbfaf6;--surface:#fff;--text:#141414;--muted:#5c5c62;--line:#e4dfd2;--shadow:#14141429;--frame-shadow:#1414141a;--barrier:#0a0a0b52;--accent:#ffc93c;--accent-pressed:#ffd76a;--on-accent:#141414;--error:#d92d20;--on-error:#fff;--focus:#141414;--focus-ring:#b4530947;--send-border:var(--text);--heading:\"Smileyface Feedback Bricolage Grotesque\", ui-sans-serif, system-ui, sans-serif;--font:\"Smileyface Feedback Figtree\", ui-sans-serif, system-ui, sans-serif}@media (prefers-color-scheme:dark){:host{--background:#0a0a0b;--surface:#111113;--text:#ededef;--muted:#a1a1a6;--line:#232326;--shadow:#00000080;--frame-shadow:#0000004d;--barrier:#05050699;--on-accent:#0a0a0b;--error:#ff6467;--on-error:#0a0a0b;--focus:#ededef;--focus-ring:#ffc93c47;--send-border:initial}}*,:before,:after{box-sizing:border-box}[hidden]{display:none!important}button{color:inherit;font:inherit;cursor:pointer;-webkit-tap-highlight-color:transparent;background:0 0;border:0;margin:0;padding:0}button:disabled{cursor:default}button:focus-visible{outline:2px solid var(--text);outline-offset:2px}.face{pointer-events:auto;touch-action:none;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none;border-radius:10.7px;width:48px;height:48px;transition:transform .15s cubic-bezier(.34,1.56,.64,1);position:fixed}.face[data-state=lifted]{transform:scale(1.06)}.face[data-state=dragging]{cursor:grabbing;transform:scale(1.12)}.face.returning{transition:left .36s cubic-bezier(.33,1,.68,1),top .36s cubic-bezier(.33,1,.68,1),transform .15s cubic-bezier(.34,1.56,.64,1)}.reset{border:1px solid var(--line);background:var(--surface);width:24px;height:24px;box-shadow:0 2px 8px var(--shadow);color:var(--text);pointer-events:auto;border-radius:50%;place-items:center;transition:opacity .15s,background-color .15s;display:grid;position:fixed}.reset:hover{background:var(--background)}.reset svg{width:12px;height:12px}.face:focus-visible{outline-offset:4px}.face canvas{pointer-events:none;width:96px;height:96px;position:absolute;top:-24px;left:-24px}.label{background:var(--text);box-shadow:0 2px 8px var(--shadow);color:var(--background);font:600 13px/1.2 var(--font);white-space:nowrap;opacity:0;pointer-events:none;border-radius:999px;padding:6px 12px;transition:opacity .15s;position:fixed;transform:translateY(-50%)}.label.shown{opacity:1}.dialog{width:100%;max-width:none;height:100%;max-height:none;padding:max(32px, env(safe-area-inset-top)) max(32px, env(safe-area-inset-right)) max(32px, env(safe-area-inset-bottom)) max(32px, env(safe-area-inset-left));color:var(--text);font:400 15px/1.35 var(--font);overscroll-behavior:contain;pointer-events:auto;background:0 0;border:0;margin:0;position:fixed;inset:0;overflow:hidden}.dialog[open]{justify-content:center;align-items:center;display:flex}.dialog::backdrop{background:0 0}.barrier{background:var(--barrier);position:fixed;inset:0}.card{isolation:isolate;flex-direction:column;gap:18px;width:min(1080px,100%);max-height:min(760px,100%);padding:20px 24px 24px;display:flex;position:relative}.back{z-index:-1;border:1px solid var(--line);background:var(--surface);box-shadow:0 12px 40px var(--shadow);border-radius:28px;position:absolute;inset:0}.header{align-items:center;display:flex}.title{font:700 24px/1.2 var(--heading);flex:1;margin:0}.close{width:40px;height:40px;color:var(--muted);border-radius:50%;place-items:center;display:grid}.close svg{width:14px;height:14px;overflow:visible}.body{flex-direction:column;gap:14px;min-height:0;display:flex}.body.wide{flex-direction:row;align-items:flex-start;gap:24px}.body.wide .column{justify-content:flex-start}.column{flex-direction:column;align-items:center;gap:14px;min-width:0;display:flex}.body.wide .column{flex:1}.frame{box-shadow:0 4px 16px var(--frame-shadow);transform-origin:0 0;border-radius:16px;flex:none;position:relative;overflow:hidden}.frame canvas,.overlay,.edge{width:100%;height:100%;display:block;position:absolute;inset:0}.ink{touch-action:none}.ink.enabled{cursor:crosshair}.edge{border:1px solid var(--line);border-radius:inherit;pointer-events:none}.hint{pointer-events:none;justify-content:center;transition:opacity .25s;display:flex;position:absolute;bottom:12px;left:8px;right:8px}.hint.hidden{opacity:0}.hint span{background:color-mix(in srgb, var(--text) 85%, transparent);color:var(--background);font:600 12px/1.35 var(--font);text-align:center;border-radius:999px;padding:4px 12px}.tools{border:1px solid var(--line);background:var(--surface);box-shadow:0 2px 12px var(--shadow);border-radius:999px;align-items:center;padding:2px 6px;display:flex}.ink-button{border-radius:50%;place-items:center;width:40px;height:40px;display:grid}.ink-button span{border:2px solid #0000;border-radius:50%;width:30px;height:30px;padding:3px;transition:border-color .15s}.ink-button[aria-pressed=true] span{border-color:var(--text)}.ink-button span:after{content:\"\";border:1px solid var(--line);background:var(--ink);border-radius:50%;width:100%;height:100%;display:block}.divider{background:var(--line);width:1px;height:24px;margin:0 6px}.text-button{color:var(--text);font:500 16px/1.35 var(--font);border-radius:12px;padding:10px 12px}.text-button:disabled{color:color-mix(in srgb, var(--text) 35%, transparent)}.composer{flex-direction:column;display:flex}.body.wide .composer{flex:none;width:340px}.field{border:1px solid var(--line);background:var(--background);border-radius:18px;flex-direction:column;min-height:0;padding:14px 8px 8px 16px;transition:border-color .15s,box-shadow .15s;display:flex}.field:focus-within{border-color:var(--focus);box-shadow:0 0 0 3px var(--focus-ring)}textarea{width:100%;min-height:0;color:var(--text);caret-color:var(--text);font:400 16px/1.45 var(--font);resize:none;background:0 0;border:0;outline:0;flex:1;margin:0;padding:0 8px 0 0;display:block;overflow-y:hidden}textarea::placeholder{color:var(--muted);opacity:1}textarea::selection{background:color-mix(in srgb, var(--accent) 45%, transparent)}.field-bar{align-items:center;gap:8px;margin-top:6px;display:flex}.note{min-width:0;color:var(--muted);font:500 13px/1.35 var(--font);flex:1;margin:0}.note.error{color:var(--error)}.account{flex-direction:column;gap:8px;margin-bottom:12px;display:flex}.account-row{align-items:center;gap:10px;min-height:36px;display:flex}.avatar{background:var(--accent);width:28px;height:28px;color:var(--on-accent);font:700 12px/1 var(--font);border-radius:50%;flex:none;place-items:center;display:grid;position:relative;overflow:hidden}.avatar img{object-fit:cover;width:100%;height:100%;position:absolute;inset:0}.avatar.anonymous{background:var(--line);color:var(--muted)}.avatar svg{fill:none;stroke:currentColor;stroke-width:1.6px;stroke-linecap:round;width:18px;height:18px}.account-name{min-width:0;color:var(--text);font:600 15px/1.35 var(--font);text-overflow:ellipsis;white-space:nowrap;flex:1;overflow:hidden}.account-action{padding:6px 10px;font-size:14px}.account-title{color:var(--text);font:600 14px/1.35 var(--font);margin:0}.account-input{border:1px solid var(--line);background:var(--background);width:100%;color:var(--text);font:400 16px/1.35 var(--font);border-radius:12px;outline:0;margin:0;padding:10px 14px;transition:border-color .15s,box-shadow .15s}.account-input:focus{border-color:var(--focus);box-shadow:0 0 0 3px var(--focus-ring)}.account-input::placeholder{color:var(--muted);opacity:1}.account-buttons{justify-content:flex-end;align-items:center;gap:4px;display:flex}.account-buttons .text-button{padding:8px 12px;font-size:14px}.account-go{background:var(--text);color:var(--background);font:600 14px/1.35 var(--font);border-radius:999px;padding:8px 16px}.account-go:disabled{opacity:.45}.mic{width:36px;height:36px;color:var(--text);border-radius:50%;flex:none;place-items:center;margin-left:auto;transition:background-color .15s,color .15s;display:grid}.mic:enabled:hover{background:color-mix(in srgb, var(--text) 8%, transparent)}.mic svg{width:20px;height:20px}.mic.listening,.mic.listening:enabled:hover{background:var(--error);color:var(--on-error)}.mic:disabled svg{opacity:.35}.footer{align-items:center;display:flex}.keys{gap:4px;display:flex}@media (hover:none) and (pointer:coarse){.keys{visibility:hidden}}kbd{border:1px solid var(--line);background:var(--background);min-width:26px;color:var(--muted);font:600 12px/1.35 var(--font);text-align:center;border-radius:7px;padding:3px 7px}.spacer{flex:1}.cancel{margin-right:4px}.send{border-radius:999px;padding:6px 8px}.send span{--fill:var(--accent);border:2px solid var(--send-border,var(--fill));background:var(--fill);color:var(--on-accent);font:700 15px/1.35 var(--font);border-radius:999px;padding:7px 16px;transition:background-color .1s,border-color .1s,opacity .15s;display:block}.send:enabled:hover span,.send:enabled:active span{--fill:var(--accent-pressed)}.send:disabled span{opacity:.45}.intro-layer{z-index:1;padding:max(16px, env(safe-area-inset-top)) max(16px, env(safe-area-inset-right)) max(16px, env(safe-area-inset-bottom)) max(16px, env(safe-area-inset-left));background:var(--barrier);opacity:0;pointer-events:auto;place-items:center;transition:opacity .22s;display:grid;position:fixed;inset:0}.intro-layer.shown{opacity:1}.intro{border:1px solid var(--line);background:var(--surface);width:min(420px,100%);box-shadow:0 12px 40px var(--shadow);color:var(--text);font:400 14px/1.45 var(--font);border-radius:24px;flex-direction:column;gap:14px;padding:20px 20px 16px;transition:transform .26s cubic-bezier(.33,1,.68,1);display:flex;transform:translateY(8px)scale(.98)}.intro-layer.shown .intro{transform:none}.intro-head{align-items:flex-start;gap:14px;display:flex}.intro-smiley{flex:none;width:44px;height:44px}.intro-text{flex-direction:column;gap:6px;display:flex}.intro-title{font:700 17px/1.25 var(--heading);margin:0}.intro-body{color:var(--muted);margin:0}.intro-footer{align-items:center;gap:12px;display:flex}.check{color:var(--muted);font:500 13px/1.3 var(--font);cursor:pointer;flex:1;align-items:center;gap:8px;display:flex}.check input{width:16px;height:16px;accent-color:var(--text);cursor:pointer;margin:0}.check input:focus-visible{outline:2px solid var(--text);outline-offset:2px}.got-it{border:2px solid var(--send-border,var(--accent));background:var(--accent);color:var(--on-accent);font:700 14px/1.35 var(--font);border-radius:999px;padding:7px 16px;transition:background-color .1s}.got-it:hover,.got-it:active{background:var(--accent-pressed)}", Rt = "data:font/woff2;base64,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", zt = "data:font/woff2;base64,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", Bt = "Smileyface Feedback Bricolage Grotesque", Vt = "Smileyface Feedback Figtree", Ht = null;
function Ut() {
	return Ht ??= Promise.all([new FontFace(Bt, Wt(Rt), { weight: "700" }), new FontFace(Vt, Wt(zt), { weight: "300 900" })].map((e) => (document.fonts.add(e), e.load()))).catch(() => void 0), Ht;
}
function Wt(e) {
	let t = atob(e.slice(e.indexOf(",") + 1));
	return Uint8Array.from(t, (e) => e.charCodeAt(0));
}
// src/intro.ts
var Gt = class {
	onClosed;
	layer = document.createElement("div");
	card = document.createElement("section");
	title = document.createElement("h2");
	body = document.createElement("p");
	checkbox = document.createElement("input");
	checkLabel = document.createElement("span");
	gotIt = document.createElement("button");
	closed = !1;
	constructor(e, t, n) {
		this.onClosed = n, this.layer.className = "intro-layer", this.card.className = "intro", this.card.setAttribute("role", "dialog"), this.card.setAttribute("aria-modal", "true"), this.card.setAttribute("aria-labelledby", "intro-title"), this.card.setAttribute("aria-describedby", "intro-body"), this.title.id = "intro-title", this.title.className = "intro-title", this.body.id = "intro-body", this.body.className = "intro-body";
		let r = document.createElement("div");
		r.className = "intro-text", r.append(this.title, this.body);
		let i = document.createElement("div");
		i.className = "intro-head", i.append(Kt(), r), this.checkbox.type = "checkbox";
		let a = document.createElement("label");
		a.className = "check", a.append(this.checkbox, this.checkLabel), this.gotIt.type = "button", this.gotIt.className = "got-it";
		let o = document.createElement("div");
		o.className = "intro-footer", o.append(a, this.gotIt), this.card.append(i, o), this.layer.append(this.card), this.setTexts(t), this.gotIt.addEventListener("click", () => this.close()), this.layer.addEventListener("click", (e) => {
			e.target === this.layer && this.close();
		}), this.layer.addEventListener("keydown", (e) => {
			e.key === "Escape" && this.close();
		}), e.append(this.layer), requestAnimationFrame(() => this.layer.classList.add("shown")), this.gotIt.focus({ preventScroll: !0 });
	}
	setTexts(e) {
		this.title.textContent = e.smileyTitle, this.body.textContent = e.smileyBody, this.checkLabel.textContent = e.dontShowAgain, this.gotIt.textContent = e.gotIt;
	}
	close() {
		this.closed || (this.closed = !0, this.layer.remove(), this.onClosed(this.checkbox.checked));
	}
};
function Kt() {
	let e = "http://www.w3.org/2000/svg", t = document.createElementNS(e, "svg");
	t.setAttribute("class", "intro-smiley"), t.setAttribute("viewBox", "1 1 32 32"), t.setAttribute("aria-hidden", "true");
	for (let [n, r] of [
		["rect", {
			x: "1",
			y: "1",
			width: "32",
			height: "32",
			rx: "7.16",
			fill: "#FFC93C"
		}],
		["circle", {
			cx: "12",
			cy: "14",
			r: "2",
			fill: "#141414"
		}],
		["path", {
			d: "M20 14.9C20.5 12.3 23.5 12.3 24 14.9M10.5 20.5C14 24.5 20 24.5 23.5 20.5",
			fill: "none",
			stroke: "#141414",
			"stroke-width": "2.2",
			"stroke-linecap": "round"
		}]
	]) {
		let i = document.createElementNS(e, n);
		for (let [e, t] of Object.entries(r)) i.setAttribute(e, t);
		t.append(i);
	}
	return t;
}
// src/report.ts
function qt(e) {
	let { user: t } = e;
	return [
		["message", e.message],
		["appVersion", e.appVersion],
		["buildNumber", e.buildNumber],
		["stage", e.stage],
		["platform", e.platform],
		["osVersion", e.osVersion],
		["locale", e.locale],
		["route", e.route],
		...t?.id == null ? [] : [["userId", t.id]],
		...t?.email == null ? [] : [["email", t.email]],
		["sentAt", e.sentAt.toISOString()]
	];
}
async function Jt(e, t, n, r) {
	if (String(e) === "") return !1;
	let i = new FormData();
	for (let [e, n] of qt(t)) i.append(e, n);
	i.append("screenshot", n, "screenshot.png");
	try {
		return (await fetch(e, {
			method: "POST",
			headers: r ? { authorization: `Bearer ${r}` } : {},
			body: i,
			credentials: "omit",
			redirect: "manual"
		})).ok;
	} catch {
		return !1;
	}
}
// src/store.ts
var K = {
	x: 1,
	y: 1
}, q = {
	position: "smileyface-feedback:position",
	introHidden: "smileyface-feedback:intro-hidden",
	introShown: "smileyface-feedback:intro-shown"
};
function Yt() {
	try {
		let e = JSON.parse(localStorage.getItem(q.position) ?? "null");
		if (tn(e)) return e;
	} catch {}
	return K;
}
function Xt(e) {
	try {
		Zt(e) ? localStorage.removeItem(q.position) : localStorage.setItem(q.position, JSON.stringify(e));
	} catch {}
}
function Zt({ x: e, y: t }) {
	return e === K.x && t === K.y;
}
function Qt() {
	try {
		return localStorage.getItem(q.introHidden) === null && sessionStorage.getItem(q.introShown) === null;
	} catch {
		return !0;
	}
}
function $t() {
	try {
		sessionStorage.setItem(q.introShown, "1");
	} catch {}
}
function en() {
	try {
		localStorage.setItem(q.introHidden, "1");
	} catch {}
}
function tn(e) {
	if (typeof e != "object" || !e) return !1;
	let { x: t, y: n } = e;
	return [t, n].every((e) => typeof e == "number" && e >= 0 && e <= 1);
}
// src/smiley.ts
var J = 48, Y = 20, nn = 4200, X = 96, rn = {
	mouse: 3,
	touch: 10
}, an = 24, on = 22, sn = 34 - J / 2, cn = "#FFC93C", Z = "#141414", ln = class {
	onOpen;
	element;
	button;
	canvas;
	label;
	resetButton;
	motion = window.matchMedia("(prefers-reduced-motion: reduce)");
	start = performance.now();
	at = Yt();
	hovered = !1;
	focused = !1;
	dragging = !1;
	grab = null;
	dragged = !1;
	frame = 0;
	constructor(e, t, n) {
		this.onOpen = n, this.element = document.createElement("div"), this.element.className = "smiley", this.label = document.createElement("div"), this.label.className = "label", this.label.setAttribute("aria-hidden", "true"), this.button = document.createElement("button"), this.button.type = "button", this.button.className = "face", this.canvas = document.createElement("canvas"), this.canvas.setAttribute("aria-hidden", "true"), this.button.append(this.canvas), this.resetButton = document.createElement("button"), this.resetButton.type = "button", this.resetButton.className = "reset", this.resetButton.append(mn()), this.element.append(this.label, this.button, this.resetButton), e.append(this.element), this.setTexts(t), this.button.addEventListener("click", this.onClick), this.button.addEventListener("pointerdown", this.onPointerDown), this.button.addEventListener("pointermove", this.onPointerMove), this.button.addEventListener("pointerup", this.onPointerEnd), this.button.addEventListener("pointercancel", this.onPointerEnd), this.button.addEventListener("pointerenter", this.onPointerEnter), this.button.addEventListener("pointerleave", this.onPointerLeave), this.button.addEventListener("focus", this.onFocusChange), this.button.addEventListener("blur", this.onFocusChange), this.resetButton.addEventListener("click", this.reset), this.button.addEventListener("transitionend", this.onReturned), window.addEventListener("resize", this.place), this.motion.addEventListener("change", this.animate), this.place(), this.animate();
	}
	setTexts(e) {
		this.label.textContent = e.title, this.button.setAttribute("aria-label", e.open), this.resetButton.setAttribute("aria-label", e.reset), this.resetButton.title = e.reset;
	}
	topLeft() {
		let e = this.room();
		return {
			left: Y + this.at.x * e.width,
			top: Y + this.at.y * e.height
		};
	}
	show() {
		this.element.hidden = !1, this.place(), this.animate();
	}
	hide() {
		this.element.hidden = !0, this.hovered = this.focused = this.dragging = !1, cancelAnimationFrame(this.frame);
	}
	focus() {
		this.button.focus({ preventScroll: !0 });
	}
	destroy() {
		this.hide(), window.removeEventListener("resize", this.place), this.motion.removeEventListener("change", this.animate), this.element.remove();
	}
	room() {
		return {
			width: Math.max(0, window.innerWidth - J - 40),
			height: Math.max(0, window.innerHeight - J - 40)
		};
	}
	place = () => {
		let { left: e, top: t } = this.topLeft(), n = e + J / 2 > window.innerWidth / 2, r = !Zt(this.at);
		this.button.style.left = `${e}px`, this.button.style.top = `${t}px`, this.resetButton.hidden = !r, this.resetButton.style.left = `${e + J / 2 + on - an / 2}px`, this.resetButton.style.top = `${t + J / 2 + on - an / 2}px`;
		let i = 10 + (r && !n ? sn : 0);
		this.label.style.top = `${t + J / 2}px`, this.label.style.left = n ? "" : `${e + J + i}px`, this.label.style.right = n ? `${window.innerWidth - e + i}px` : "", this.restyle();
	};
	restyle() {
		let e = this.hovered || this.focused;
		this.button.dataset.state = this.dragging ? "dragging" : e ? "lifted" : "", this.label.classList.toggle("shown", e && !this.dragging);
	}
	reset = () => {
		this.at = K, Xt(K), this.motion.matches || this.button.classList.add("returning"), this.place(), this.focus();
	};
	onReturned = (e) => {
		(e.propertyName === "top" || e.propertyName === "left") && this.button.classList.remove("returning");
	};
	onClick = (e) => {
		this.dragged && e.detail !== 0 ? this.dragged = !1 : this.onOpen();
	};
	onPointerDown = (e) => {
		e.button === 0 && (this.grab = {
			x: e.clientX - this.button.offsetLeft,
			y: e.clientY - this.button.offsetTop,
			pointer: e.pointerId,
			clientX: e.clientX,
			clientY: e.clientY,
			slop: e.pointerType === "mouse" ? rn.mouse : rn.touch
		}, this.dragged = !1, this.button.setPointerCapture(e.pointerId));
	};
	onPointerMove = (e) => {
		let t = this.grab;
		if (!t || t.pointer !== e.pointerId || !this.dragging && Math.abs(e.clientX - t.clientX) + Math.abs(e.clientY - t.clientY) <= t.slop) return;
		this.dragging = this.dragged = !0;
		let n = this.room(), r = (e, t) => t === 0 ? 0 : Math.min(1, Math.max(0, (e - Y) / t));
		this.at = {
			x: r(e.clientX - t.x, n.width),
			y: r(e.clientY - t.y, n.height)
		}, this.place();
	};
	onPointerEnd = (e) => {
		this.grab?.pointer === e.pointerId && (this.grab = null, this.dragging && Xt(this.at), this.dragging = !1, this.place());
	};
	onPointerEnter = (e) => {
		e.pointerType === "mouse" && (this.hovered = !0, this.restyle());
	};
	onPointerLeave = () => {
		this.hovered = !1, this.restyle();
	};
	onFocusChange = () => {
		this.focused = this.button.matches(":focus-visible"), this.restyle();
	};
	animate = () => {
		if (cancelAnimationFrame(this.frame), this.element.hidden) return;
		let e = this.motion.matches, t = e ? 0 : (performance.now() - this.start) % nn / nn;
		this.paint(t), e || (this.frame = requestAnimationFrame(this.animate));
	};
	paint(e) {
		let t = window.devicePixelRatio || 1, n = Math.round(X * t);
		this.canvas.width !== n && (this.canvas.width = this.canvas.height = n);
		let r = this.canvas.getContext("2d");
		r && (r.setTransform(t, 0, 0, t, 0, 0), r.clearRect(0, 0, X, X), fn(r, X / 2, X / 2, J, e, this.hovered || this.focused || this.dragging));
	}
};
function un(e, t, n) {
	return e < t || e > n ? 0 : Math.sin((e - t) / (n - t) * Math.PI);
}
var Q = {
	corner: .2237,
	eye: {
		x: 12,
		y: 14,
		radius: 2
	},
	wink: [
		20,
		14.9,
		20.5,
		12.3,
		23.5,
		12.3,
		24,
		14.9
	],
	smile: [
		10.5,
		20.5,
		14,
		24.5,
		20,
		24.5,
		23.5,
		20.5
	],
	stroke: 2.2
};
function dn(e, t, n, r) {
	let i = 2 * r * Q.corner;
	e.beginPath(), e.moveTo(t - r + i, n - r), e.arcTo(t + r, n - r, t + r, n + r, i), e.arcTo(t + r, n + r, t - r, n + r, i), e.arcTo(t - r, n + r, t - r, n - r, i), e.arcTo(t - r, n - r, t + r, n - r, i), e.closePath();
}
function fn(e, t, n, r, i, a) {
	let o = r / 2;
	for (let r of [0, .12]) {
		let a = (i - r) / .5;
		a <= 0 || a >= 1 || (dn(e, t, n, o * (1 + .6 * (1 - (1 - a) ** 3))), e.strokeStyle = `rgb(255 201 60 / ${.55 * (1 - a)})`, e.lineWidth = 3 * (1 - a) + .5, e.stroke());
	}
	e.save(), e.shadowColor = "rgb(0 0 0 / 0.3)", e.shadowBlur = a ? 14 : 8, e.shadowOffsetY = a ? 4 : 2, dn(e, t, n, o), e.fillStyle = cn, e.fill(), e.restore();
	let s = r / 32, c = (e, r) => [t - o + (e - 1) * s, n - o + (r - 1) * s], l = 1 - .85 * un(i, .78, .84);
	e.beginPath(), e.ellipse(...c(Q.eye.x, Q.eye.y), Q.eye.radius * s, Q.eye.radius * s * l, 0, 0, 2 * Math.PI), e.fillStyle = Z, e.fill(), e.strokeStyle = Z, e.lineWidth = Q.stroke * s, e.lineCap = "round";
	for (let [t, n, r, i, a, o, s, l] of [Q.wink, Q.smile]) e.beginPath(), e.moveTo(...c(t, n)), e.bezierCurveTo(...c(r, i), ...c(a, o), ...c(s, l)), e.stroke();
	for (let [r, a, s, c] of [
		[
			o * 1.15,
			-o * 1.15,
			o * .36,
			.18
		],
		[
			o * 1.4,
			-o * .25,
			o * .22,
			.3
		],
		[
			-o * 1.2,
			-o * .95,
			o * .26,
			.42
		]
	]) {
		let o = un(i, c, c + .22);
		o !== 0 && pn(e, t + r, n + a, s * o, o * Math.PI / 6);
	}
}
function pn(e, t, n, r, i) {
	let a = (e) => {
		let a = i + e * Math.PI / 2 - Math.PI / 2;
		return [t + Math.cos(a) * r, n + Math.sin(a) * r];
	};
	e.beginPath(), e.moveTo(...a(0));
	for (let r = 1; r <= 4; r++) e.quadraticCurveTo(t, n, ...a(r));
	e.closePath(), e.fillStyle = cn, e.fill(), e.strokeStyle = Z, e.lineWidth = 1.2, e.lineJoin = "round", e.stroke();
}
function mn() {
	let e = "http://www.w3.org/2000/svg", t = document.createElementNS(e, "svg");
	for (let [e, n] of Object.entries({
		viewBox: "0 0 16 16",
		fill: "none",
		stroke: "currentColor",
		"stroke-width": "1.8",
		"stroke-linecap": "round",
		"stroke-linejoin": "round",
		"aria-hidden": "true"
	})) t.setAttribute(e, n);
	for (let n of [
		"M4 4L11 11",
		"M11 5.5V11H5.5",
		"M14 2V14H2"
	]) {
		let r = document.createElementNS(e, "path");
		r.setAttribute("d", n), t.append(r);
	}
	return t;
}
// src/texts.ts
var hn = {
	title: "Feedback",
	cancel: "Cancel",
	send: "Send",
	sending: "Sending…",
	message: "What should be different?",
	hint: "Draw on the screenshot",
	undo: "Undo",
	dictate: "Dictate",
	stopDictating: "Stop dictating",
	listening: "Listening…",
	speechUnavailable: "Speech recognition is not available.",
	failed: "It could not be sent. Try again.",
	open: "Send feedback",
	close: "Close",
	reset: "Back to the corner",
	smileyTitle: "Feedback, one click away",
	smileyBody: "Click the smiley to share feedback with your team, directly on smileyface.dev.",
	dontShowAgain: "Don't show again",
	gotIt: "Got it",
	anonymous: "Anonymous",
	signIn: "Sign in",
	signOut: "Sign out",
	signInTitle: "Sign in with your smileyface account",
	email: "Email",
	sendCode: "Send code",
	codeSent: "Enter the code we emailed you.",
	code: "Code",
	noAccount: "There is no smileyface account with this email.",
	wrongCode: "The code is wrong or has expired.",
	notMember: "This account isn't part of this project. Ask the team to add you.",
	tooMany: "Too many tries. Wait a few minutes, then try again.",
	signInFailed: "Signing in failed. Try again."
}, gn = {
	title: "Feedback",
	cancel: "Abbrechen",
	send: "Senden",
	sending: "Wird gesendet…",
	message: "Was soll anders sein?",
	hint: "Zeichne auf den Screenshot",
	undo: "Rückgängig",
	dictate: "Diktieren",
	stopDictating: "Diktat beenden",
	listening: "Hört zu…",
	speechUnavailable: "Spracherkennung ist nicht verfügbar.",
	failed: "Es konnte nicht gesendet werden. Versuch es noch mal.",
	open: "Feedback senden",
	close: "Schließen",
	reset: "Zurück in die Ecke",
	smileyTitle: "Feedback mit einem Klick",
	smileyBody: "Klick auf den Smiley und teile Feedback mit deinem Team, direkt auf smileyface.dev.",
	dontShowAgain: "Nicht mehr anzeigen",
	gotIt: "Verstanden",
	anonymous: "Anonym",
	signIn: "Anmelden",
	signOut: "Abmelden",
	signInTitle: "Mit deinem smileyface-Konto anmelden",
	email: "E-Mail",
	sendCode: "Code senden",
	codeSent: "Gib den Code ein, den wir dir gemailt haben.",
	code: "Code",
	noAccount: "Zu dieser E-Mail gibt es kein smileyface-Konto.",
	wrongCode: "Der Code ist falsch oder abgelaufen.",
	notMember: "Dieses Konto gehört nicht zu diesem Projekt. Bitte das Team, dich hinzuzufügen.",
	tooMany: "Zu viele Versuche. Warte ein paar Minuten und versuch es dann noch einmal.",
	signInFailed: "Die Anmeldung hat nicht geklappt. Versuch es noch einmal."
}, _n = {
	title: "Geri bildirim",
	cancel: "İptal",
	send: "Gönder",
	sending: "Gönderiliyor…",
	message: "Ne farklı olmalı?",
	hint: "Ekran görüntüsünün üzerine çiz",
	undo: "Geri al",
	dictate: "Dikte et",
	stopDictating: "Dikteyi durdur",
	listening: "Dinleniyor…",
	speechUnavailable: "Konuşma tanıma kullanılamıyor.",
	failed: "Gönderilemedi. Tekrar dene.",
	open: "Geri bildirim gönder",
	close: "Kapat",
	reset: "Köşeye geri",
	smileyTitle: "Tek tıkla geri bildirim",
	smileyBody: "Gülen yüze tıkla, geri bildirimini doğrudan smileyface.dev'de ekibinle paylaş.",
	dontShowAgain: "Bir daha gösterme",
	gotIt: "Anladım",
	anonymous: "Anonim",
	signIn: "Giriş yap",
	signOut: "Çıkış yap",
	signInTitle: "smileyface hesabınla giriş yap",
	email: "E-posta",
	sendCode: "Kod gönder",
	codeSent: "Sana e-postayla gönderdiğimiz kodu gir.",
	code: "Kod",
	noAccount: "Bu e-postayla bir smileyface hesabı yok.",
	wrongCode: "Kod yanlış ya da süresi dolmuş.",
	notMember: "Bu hesap bu projeye dahil değil. Ekibe seni eklemesini söyle.",
	tooMany: "Çok fazla deneme. Birkaç dakika bekle, sonra tekrar dene.",
	signInFailed: "Giriş yapılamadı. Tekrar dene."
};
function vn(e) {
	switch (e.split(/[-_]/)[0].toLowerCase()) {
		case "de": return gn;
		case "tr": return _n;
		default: return hn;
	}
}
// src/feedback.ts
function yn(e) {
	let t = e, n = () => $(t.locale) || document.documentElement.lang || navigator.language || "en", r = () => ({
		...vn(n()),
		...t.texts
	}), a = document.createElement("smileyface-feedback");
	a.setAttribute("style", "display:block;position:fixed;inset:0;z-index:2147483647;pointer-events:none;");
	let o = a.attachShadow({ mode: "open" });
	if ("adoptedStyleSheets" in o && "replaceSync" in CSSStyleSheet.prototype) {
		let e = new CSSStyleSheet();
		e.replaceSync(G), o.adoptedStyleSheets = [e];
	} else {
		let e = document.createElement("style");
		e.textContent = G, o.append(e);
	}
	document.body.append(a), Ut();
	let s = null, c = !1, l = !0, u = new ln(o, r(), () => void h()), f = null;
	e.intro !== !1 && Qt() && ($t(), f = new Gt(o, r(), (e) => {
		e && en(), f = null;
	}));
	let p = () => {
		u.setTexts(r()), f?.setTexts(r());
	}, m = new MutationObserver(p);
	m.observe(document.documentElement, {
		attributes: !0,
		attributeFilter: ["lang"]
	}), window.addEventListener("languagechange", p);
	async function h() {
		if (!(c || s || !l)) {
			c = !0, f?.close(), u.hide();
			try {
				await new Promise(requestAnimationFrame), await new Promise(requestAnimationFrame);
				let e = $(t.route) ?? window.location.pathname, c = $(t.user), f = n(), p = t.capture ? await gt(await t.capture()) : await _t(a);
				if (!l) {
					p.close();
					return;
				}
				a.toggleAttribute("open", !0);
				let m = t.enableLogin === !0, h = new d(r(), t.url, m, () => requestAnimationFrame(() => s?.relayout()));
				s = new It({
					root: o,
					screenshot: p,
					origin: () => ({
						left: 0,
						top: 0,
						width: window.innerWidth,
						height: window.innerHeight
					}),
					texts: r(),
					account: h.element,
					lang: f,
					send: async (n, r) => {
						let a = m ? i() : null;
						return Jt(t.url, {
							message: n,
							appVersion: t.appVersion ?? "",
							buildNumber: t.buildNumber ?? "",
							stage: t.stage ?? "staging",
							platform: t.platform ?? "web",
							osVersion: t.osVersion ?? "",
							locale: f.split(/[-_]/)[0].toLowerCase(),
							route: e,
							user: a ? {
								id: a.account.id,
								email: a.account.email
							} : c,
							sentAt: /* @__PURE__ */ new Date()
						}, r, a?.token);
					},
					onClosed: () => {
						s = null, a.toggleAttribute("open", !1), l && (u.show(), u.focus());
					}
				});
			} catch (e) {
				console.warn("smileyface-feedback: the screenshot could not be taken.", e), l && u.show();
			} finally {
				c = !1;
			}
		}
	}
	return {
		open: h,
		update(e) {
			t = {
				...t,
				...e
			}, p();
		},
		detach() {
			l && (l = !1, m.disconnect(), window.removeEventListener("languagechange", p), f?.close(), s?.dispose(), u.destroy(), a.remove());
		}
	};
}
function $(e) {
	return typeof e == "function" ? e() : e;
}
export { yn as attachFeedback, hn as englishTexts, gn as germanTexts, vn as textsForLanguage, _n as turkishTexts };
