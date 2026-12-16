/* GCP Solutions Labs · shared interactive solution report.
   Each lab's solution-report.html sets window.D (its data) and loads this file. No CDN, no tracking. */
(function () {
  "use strict";
  const D = window.D, NS = "http://www.w3.org/2000/svg";
  const $ = q => document.querySelector(q), $$ = q => [...document.querySelectorAll(q)];
  const W = D.width || 1200, H = D.height || 640, NW = 172, NH = 54;
  const nodes = Object.fromEntries(D.nodes.map(n => [n.id, n]));
  const paths = Object.fromEntries(D.paths.map(p => [p.id, p]));
  const el = (t, a, p) => { const e = document.createElementNS(NS, t); for (const k in a) e.setAttribute(k, a[k]); if (p) p.appendChild(e); return e; };
  const esc = s => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;");

  // ---- page frame ----
  document.title = D.code + " · " + D.title;
  $("#hdr").innerHTML = '<div class="kick">' + esc(D.code) + " · GCP Solutions Labs · SecureTechWithJKA</div><h1>" + esc(D.title) +
    "</h1><p>" + D.summary + '</p><span class="status">' + esc(D.status) + "</span>";

  // ---- diagram ----
  const svg = $("#diagram");
  svg.setAttribute("viewBox", "0 0 " + W + " " + H);
  const defs = el("defs", {}, svg);
  D.paths.forEach(p => {
    const m = el("marker", { id: "ah-" + p.id, viewBox: "0 0 10 10", refX: 9, refY: 5, markerWidth: 7, markerHeight: 7, orient: "auto-start-reverse" }, defs);
    el("path", { d: "M0,0 L10,5 L0,10 z", fill: p.color }, m);
  });
  (D.zones || []).forEach(z => {
    const g = el("g", { class: "zone " + (z.kind || "") }, svg);
    el("rect", { x: z.x, y: z.y, width: z.w, height: z.h, rx: 14 }, g);
    const t = el("text", { x: z.x + 14, y: z.y + 20 }, g); t.textContent = z.label.toUpperCase();
  });
  const box = n => ({ w: n.w || NW, h: n.h || NH });
  // clip a segment end to the node's box border
  function clip(n, tx, ty) {
    const b = box(n), dx = tx - n.x, dy = ty - n.y;
    if (!dx && !dy) return [n.x, n.y];
    const sx = dx ? (b.w / 2 + 4) / Math.abs(dx) : Infinity, sy = dy ? (b.h / 2 + 4) / Math.abs(dy) : Infinity, s = Math.min(sx, sy);
    return [n.x + dx * s, n.y + dy * s];
  }
  const eg = el("g", {}, svg), ng = el("g", {}, svg), lg = el("g", {}, svg);
  D.edges.forEach((e, i) => {
    const a = nodes[e.from], b = nodes[e.to], p = paths[e.path];
    const pts = [[a.x, a.y], ...(e.via || []), [b.x, b.y]];
    pts[0] = clip(a, pts[1][0], pts[1][1]);
    pts[pts.length - 1] = clip(b, pts[pts.length - 2][0], pts[pts.length - 2][1]);
    const pl = el("polyline", { points: pts.map(q => q.join(",")).join(" "), stroke: p.color, class: "edge" + (p.dash ? " dash" : ""),
      "marker-end": "url(#ah-" + p.id + ")" }, eg);
    pl.dataset.path = e.path; pl.dataset.act = e.act || 1; pl.dataset.ends = e.from + " " + e.to; pl.dataset.id = e.id || ("e" + i);
    if (e.label) {
      const m = Math.floor((pts.length - 1) / 2), [x1, y1] = pts[m], [x2, y2] = pts[m + 1];
      const t = el("text", { x: (x1 + x2) / 2 + (e.lx || 0), y: (y1 + y2) / 2 - 6 + (e.ly || 0), "text-anchor": "middle", class: "elabel" }, lg);
      t.textContent = e.label; t.dataset.path = e.path; t.dataset.act = e.act || 1; t.dataset.ends = e.from + " " + e.to;
    }
  });
  const kindColor = { home: "#2F6FA8", prop: "#8A97A8", ref: "#9AA7B6", attack: "#E0245E", actor: "#0B1F3A" };
  D.nodes.forEach(n => {
    const b = box(n), g = el("g", { class: "node " + (n.kind || "home"), transform: "translate(" + (n.x - b.w / 2) + "," + (n.y - b.h / 2) + ")" }, ng);
    g.dataset.id = n.id; g.dataset.act = n.act || 1; g.dataset.paths = (n.paths || []).join(" ");
    el("rect", { class: "box", width: b.w, height: b.h, rx: 9 }, g);
    el("rect", { class: "bar", x: 0, y: 8, width: 4, height: b.h - 16, fill: kindColor[n.kind || "home"] }, g);
    const lines = n.label.split("\n"), y0 = b.h / 2 - (lines.length - 1) * 7 + (n.sub ? -4 : 4);
    lines.forEach((l, i) => { const t = el("text", { x: b.w / 2, y: y0 + i * 14, class: "nlabel" }, g); t.textContent = l; });
    if (n.sub) { const t = el("text", { x: b.w / 2, y: y0 + (lines.length - 1) * 14 + 15, class: "nsub" }, g); t.textContent = n.sub; }
    if (n.tag) { const t = el("text", { x: b.w - 6, y: 11, class: "ntag" }, g); t.textContent = n.tag; }
    const on = () => select(n.id); g.addEventListener("click", on);
  });
  const offTxt = el("g", {}, svg);

  // ---- controls ----
  const bar = $("#controls"); let timer = null;
  function stop() { if (timer) { clearTimeout(timer); timer = null; } }
  function press(b) { $$("button").forEach(x => x.setAttribute("aria-pressed", x === b ? "true" : "false")); }
  function label(t) { const s = document.createElement("span"); s.textContent = t; bar.appendChild(s); }
  function button(t, fn, cls) { const b = document.createElement("button"); b.textContent = t; if (cls) b.className = cls;
    b.onclick = () => { stop(); if (b.getAttribute("aria-pressed") === "true") { reset(); press(null); intro(); return; } reset(); press(b); fn(b); }; bar.appendChild(b); return b; }
  function reset() {
    $$(".node,.edge,.elabel").forEach(e => e.classList.remove("dim", "pulse", "off", "sel", "run"));
    $$("#acts tr").forEach(r => r.classList.remove("on")); offTxt.innerHTML = "";
  }
  function show(fn, fe) {
    $$(".node").forEach(e => e.classList.toggle("dim", !fn(e)));
    $$(".edge,.elabel").forEach(e => e.classList.toggle("dim", !fe(e)));
  }
  function panel(h, body) { $("#panel").innerHTML = "<h2>" + h + "</h2>" + body; }
  function intro() { panel("How to read this", D.howto || "<p>Pick a <b>path</b>, an <b>act</b>, or press <b>play</b>. Click any service for its job here.</p>"); }

  label("Paths");
  D.paths.filter(p => !p.hidden).forEach(p => button(p.label, () => {
    show(n => n.dataset.paths.split(" ").includes(p.id), e => e.dataset.path === p.id);
    $$(".edge").forEach(e => e.classList.toggle("run", e.dataset.path === p.id));
    panel(p.label, "<p>" + p.desc + "</p>");
  }));
  label("Build");
  D.acts.forEach(a => button(a.n + " · " + a.title, () => {
    show(n => +n.dataset.act <= a.n, e => +e.dataset.act <= a.n);
    $$(".node").forEach(n => n.classList.toggle("pulse", +n.dataset.act === a.n));
    $$("#acts tr").forEach(r => r.classList.toggle("on", r.dataset.n == a.n));
    panel("Act " + a.n + " · " + a.title, "<p>" + a.build + "</p><h3>Lab</h3><p>" + a.lab + "</p>");
  }));
  label("Play");
  function play(steps, title, isBreak) {
    let i = 0;
    const go = () => {
      if (i >= steps.length) { stop(); return; }
      const st = steps[i], set = new Set(st.nodes);
      show(n => set.has(n.dataset.id), e => { const [f, t] = e.dataset.ends.split(" "); return set.has(f) && set.has(t) && (!st.paths || st.paths.includes(e.dataset.path)); });
      $$(".edge").forEach(e => e.classList.toggle("run", !e.classList.contains("dim")));
      $$(".node").forEach(n => { n.classList.toggle("pulse", n.dataset.id === st.focus); n.classList.toggle("off", (st.off || []).includes(n.dataset.id)); });
      offTxt.innerHTML = "";
      (st.off || []).forEach(id => { const n = nodes[id], t = el("text", { x: n.x, y: n.y - box(n).h / 2 - 8, "text-anchor": "middle", class: "offnote" }, offTxt); t.textContent = "OFF"; });
      panel(title, '<p class="step">STEP ' + (i + 1) + " OF " + steps.length + "</p><p>" + st.text + "</p>");
      i++; timer = setTimeout(go, st.ms || 4200);
    };
    go();
  }
  button("▶ " + (D.playLabel || "Play the request"), () => play(D.steps, D.playLabel || "Play the request"));
  if (D.breakit) button("⚡ " + D.breakit.label, () => play(D.breakit.steps, D.breakit.label, true), "break");

  // ---- side panel: click a service ----
  function select(id) {
    stop(); const n = nodes[id];
    $$(".node").forEach(x => x.classList.toggle("sel", x.dataset.id === id));
    const info = n.info || {};
    panel(esc(n.label.replace(/\n/g, " ")), (n.role ? "<p><i>" + n.role + "</i></p>" : "") + "<dl>" +
      Object.entries(info).map(([k, v]) => "<dt>" + k + "</dt><dd>" + v + "</dd>").join("") + "</dl>" +
      "<h3>Act</h3><p>" + (n.act || 1) + " · " + ((D.acts.find(a => a.n === (n.act || 1)) || {}).title || "") + "</p>" +
      (n.doc ? '<h3>Docs</h3><p><a href="' + n.doc + '" target="_blank" rel="noopener">' + n.doc.replace(/^https:\/\//, "") + "</a></p>" : ""));
  }

  // ---- legend and tables ----
  $("#legend").innerHTML = D.paths.map(p => '<span><i style="border-color:' + p.color + (p.dash ? ';border-top-style:dashed' : '') + '"></i>' + esc(p.label) + "</span>").join("") +
    '<span><i style="border-color:#2F6FA8;width:4px;border-top-width:14px"></i>taught here</span><span><i style="border-color:#8A97A8;width:4px;border-top-width:14px"></i>stage prop or badge</span>';
  $("#acts").innerHTML = "<tr><th>Act</th><th>What gets built</th><th>In the lab</th></tr>" +
    D.acts.map(a => '<tr data-n="' + a.n + '"><td>' + a.n + " · " + a.title + "</td><td>" + a.build + "</td><td>" + a.lab + "</td></tr>").join("");
  $("#tests").innerHTML = "<tr><th>#</th><th>Test</th><th>Expected</th><th>Result</th></tr>" +
    D.tests.map((t, i) => "<tr><td>" + (i + 1) + "</td><td>" + t[0] + "</td><td>" + t[1] + "</td><td>" + (t[2] || "not yet test-deployed") + "</td></tr>").join("");
  $("#foot").innerHTML = D.footer || "";
  intro();
})();
