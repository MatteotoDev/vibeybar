// A tiny renderer for the page: {{holes}}, <sc-if>, <sc-for>, events and refs. Elements are kept and updated in place so animations survive.
class DCLogic { setState(p) { const n = typeof p === 'function' ? p(this.state) : p; Object.assign(this.state, n); if (!this._q) { this._q = true; queueMicrotask(() => { this._q = false; this._draw(); if (this.componentDidUpdate) this.componentDidUpdate(); }); } } }
(function () {
  const HOLE = /\{\{\s*([\w.]+)\s*\}\}/g, ONE = /^\s*\{\{\s*([\w.]+)\s*\}\}\s*$/;
  const get = (sc, p) => { if (p === 'true') return true; if (p === 'false') return false; let v = sc; for (const k of p.split('.')) v = v == null ? undefined : v[k]; return v; };
  const fill = (s, sc) => s.replace(HOLE, (_, p) => { const v = get(sc, p); return v == null ? '' : v; });
  const styles = s => { const m = {}; let d = 0, b = ''; for (const c of s + ';') { if (c === '(') d++; if (c === ')') d--; if (c === ';' && !d) { const i = b.indexOf(':'); if (i > 0) m[b.slice(0, i).trim()] = b.slice(i + 1).trim(); b = ''; } else b += c; } return m; };
  function make(t, sc) {
    if (t.nodeType === 3) { const raw = t.nodeValue, n = document.createTextNode(''), dyn = raw.includes('{{'); n.nodeValue = dyn ? '' : raw; return { nodes: () => [n], up: s => { if (dyn) { const v = fill(raw, s); if (v !== n.nodeValue) n.nodeValue = v; } } }; }
    if (t.nodeType !== 1) return null;
    const tag = t.localName;
    if (tag === 'sc-if') {
      const end = document.createComment(''), path = t.getAttribute('value').match(ONE)[1]; let kids = null;
      return { nodes: () => [...(kids ? kids.flatMap(k => k.nodes()) : []), end], up: s => { const on = !!get(s, path); if (on && !kids) { kids = list(t, s); for (const k of kids) for (const n of k.nodes()) end.before(n); } else if (!on && kids) { kids.forEach(k => k.nodes().forEach(n => n.remove())); kids = null; } if (kids) kids.forEach(k => k.up(s)); } };
    }
    if (tag === 'sc-for') {
      const end = document.createComment(''), path = t.getAttribute('list').match(ONE)[1], as = t.getAttribute('as'); let rows = new Map(), order = [];
      return { nodes: () => [...order.flatMap(r => r.flatMap(k => k.nodes())), end], up: s => {
        const seen = new Map(), next = (get(s, path) || []).map((it, i) => { let key = it && it.id != null ? 'k' + it.id : 'i' + i; while (seen.has(key)) key += '+'; const q = Object.create(s); q[as] = it; const r = rows.get(key) || list(t, q); seen.set(key, r); return [r, q]; });
        rows.forEach((r, k) => { if (!seen.has(k)) r.forEach(x => x.nodes().forEach(n => n.remove())); });
        rows = seen; order = next.map(n => n[0]);
        let at = end; for (let i = next.length - 1; i >= 0; i--) { const ns = next[i][0].flatMap(k => k.nodes()); for (let j = ns.length - 1; j >= 0; j--) { if (ns[j].nextSibling !== at || ns[j].parentNode !== end.parentNode) at.before(ns[j]); at = ns[j]; } }
        next.forEach(([r, q]) => r.forEach(k => k.up(q))); } };
    }
    const el = document.createElementNS(t.namespaceURI, tag), attrs = [], on = {}; let old = {}, reffed = false;
    for (const a of t.attributes) {
      if (a.name.startsWith('hint-')) continue;
      const one = a.value.match(ONE);
      if (a.name === 'ref' && one) { attrs.push(s => { if (!reffed) { reffed = true; get(s, one[1])(el); } }); continue; }
      if (/^on[a-z]/.test(a.name) && one) { const ev = a.name === 'onchange' ? 'input' : a.name.slice(2); el.addEventListener(ev, e => on[ev] && on[ev](e)); attrs.push(s => { on[ev] = get(s, one[1]); }); continue; }
      if (a.name === 'style') { const raw = a.value; let last = null; attrs.push(s => { const v = fill(raw, s); if (v === last) return; last = v; const m = styles(v); for (const k in old) if (!(k in m)) el.style.removeProperty(k); for (const k in m) if (old[k] !== m[k]) { el.style.setProperty(k, m[k]); } old = m; }); continue; }
      if (a.name === 'value' && tag === 'input') { attrs.push(s => { const v = fill(a.value, s); if (el.value !== v) el.value = v; }); continue; }
      if (!a.value.includes('{{')) { el.setAttribute(a.name, a.value); continue; }
      let last; attrs.push(s => { const v = one ? get(s, one[1]) : fill(a.value, s); if (v !== last) { last = v; el.setAttribute(a.name, v == null ? '' : String(v)); } });
    }
    const kids = list(t, sc); kids.forEach(k => k.nodes().forEach(n => el.append(n)));
    return { nodes: () => [el], up: s => { attrs.forEach(f => f(s)); kids.forEach(k => k.up(s)); } };
  }
  const list = (t, sc) => [...t.childNodes].map(c => make(c, sc)).filter(Boolean);
  window.mountPage = (C, tpl, into) => { const c = new C(), kids = list(tpl.content, {}); kids.forEach(k => k.nodes().forEach(n => into.append(n))); c._draw = () => { const v = c.renderVals(); kids.forEach(k => k.up(v)); }; c._draw(); if (c.componentDidMount) c.componentDidMount(); return c; };
})();
