"use strict";
/* EC Gameplay Studio - UI. Vanilla JS, no dependencies. All text from i18n/<lang>.json + catalog.json. */
const LANGS = [["tr", "Türkçe"], ["en", "English"], ["es", "Español"], ["ru", "Русский"]];
const S = { lang: "tr", ui: {}, cat: null, state: null, profs: [], active: "", sel: "", page: "home",
            draft: {}, dirty: new Set(), refScope: "preset", hub: [] };

const $ = (s, r = document) => r.querySelector(s);
function h(tag, attrs, ...kids) {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs || {})) {
    if (k === "class") e.className = v;
    else if (k.startsWith("on")) e.addEventListener(k.slice(2), v);
    else if (v === true) e.setAttribute(k, "");
    else if (v !== false && v != null) e.setAttribute(k, v);
  }
  for (const c of kids.flat()) if (c != null && c !== false) e.append(c.nodeType ? c : document.createTextNode(String(c)));
  return e;
}
const t = (k) => S.ui[k] || k;
const L = (o) => (o && (o[S.lang] || o.en)) || "";

async function api(path, body) {
  const r = await fetch("/api/" + path, {
    method: body === undefined ? "GET" : "POST",
    headers: { "X-Studio-Token": window.STUDIO_TOKEN, "Content-Type": "application/json" },
    body: body === undefined ? undefined : JSON.stringify(body)
  });
  const j = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(j.error || r.statusText);
  return j;
}
function toast(msg, err) {
  const el = $("#toast"); el.textContent = msg; el.className = err ? "err" : "";
  clearTimeout(toast.t); toast.t = setTimeout(() => el.classList.add("hidden"), err ? 5000 : 3200);
}
const fail = (e) => toast(t("err") + ": " + e.message, true);

// ------------------------------------------------------------ data helpers
const cur = () => S.profs.find(p => p.name === S.sel);
function draftOf(p) { return S.draft[p.name] || (S.draft[p.name] = { gp: { ...p.gp }, adv: { ...p.adv }, ref: p.ref ? { ...p.ref } : null }); }
function observed(id, sect) {
  const v = S.profs.map(p => parseFloat((sect === "adv" ? p.adv : p.gp)[id])).filter(x => !isNaN(x)).sort((a, b) => a - b);
  if (!v.length) return null;
  return { min: v[0], max: v[v.length - 1], med: v[Math.floor(v.length / 2)] };
}
const fmt = (v, step) => (isNaN(v) ? "-" : Number(v).toFixed(step >= 1 ? 0 : step >= 0.1 ? 2 : 3));

// ------------------------------------------------------------ info modal
function showInfo(p, value, ob) {
  const body = [
    h("h3", {}, L(p.name)),
    h("p", {}, L(p.desc)),
    h("dl", { class: "kv" },
      p.game ? [h("dt", {}, t("game_setting")), h("dd", {}, h("code", {}, p.game))] : null,
      h("dt", {}, t("current")), h("dd", {}, fmt(parseFloat(value), p.step)),
      ob ? [h("dt", {}, t("your_range")), h("dd", {}, `${t("min")} ${fmt(ob.min, p.step)} · ${t("med")} ${fmt(ob.med, p.step)} · ${t("max")} ${fmt(ob.max, p.step)}`)] : null),
    h("p", {}, h("span", { class: "up" }, "▲ " + t("on_raise") + ": "), L(p.up)),
    h("p", {}, h("span", { class: "dn" }, "▼ " + t("on_lower") + ": "), L(p.down)),
    h("div", { class: "note" }, t("range_hint")),
    h("div", { class: "row" }, h("span", { class: "sp" }), h("button", { class: "btn pri", onclick: closeModal }, t("close")))
  ];
  const card = $("#modal-card"); card.replaceChildren(...body);
  $("#modal").classList.remove("hidden");
}
function closeModal() { $("#modal").classList.add("hidden"); }
$("#modal").addEventListener("click", e => { if (e.target.id === "modal") closeModal(); });
document.addEventListener("keydown", e => { if (e.key === "Escape") closeModal(); });

// ------------------------------------------------------------ parameter row
function paramRow(p, store, sect, onchange) {
  const val = parseFloat(store[p.id]);
  const ob = sect === "ref" ? null : observed(p.id, sect);
  let lo, hi;
  if (sect === "ref") { lo = p.min; hi = p.max; }
  else {
    const base = ob || { min: val || 0, max: val || 1, med: val || 0 };
    const span = Math.max(base.max - base.min, p.step * 20);
    lo = Math.min(base.min - span * 0.8, val - span * 0.3); hi = Math.max(base.max + span * 0.8, val + span * 0.3);
  }
  const range = h("input", { type: "range", min: lo, max: hi, step: p.step, value: isNaN(val) ? (lo + hi) / 2 : val });
  const num = h("input", { type: "number", step: p.step, value: isNaN(val) ? "" : fmt(val, p.step) });
  const row = h("div", { class: "prm" + (S.dirty.has(sect + ":" + p.id) ? " dirty" : "") },
    h("div", { class: "nm" }, L(p.name), h("small", {}, p.game || p.id)),
    h("div", { class: "sl" },
      ob ? h("div", { class: "band", style: `left:${((ob.min - lo) / (hi - lo)) * 100}%;width:${Math.max(((ob.max - ob.min) / (hi - lo)) * 100, 0.8)}%` }) : null,
      ob ? h("div", { class: "med", style: `left:${((ob.med - lo) / (hi - lo)) * 100}%` }) : null,
      range),
    num,
    h("button", { class: "info", title: "?", onclick: () => showInfo(p, store[p.id], ob) }, "i"));
  const set = (v) => {
    const n = parseFloat(v); if (isNaN(n)) return;
    store[p.id] = sect === "ref" && p.fmt === "%d" ? String(Math.round(n)) : n.toFixed(3);
    S.dirty.add(sect + ":" + p.id); row.classList.add("dirty"); onchange && onchange();
  };
  range.addEventListener("input", () => { num.value = fmt(range.value, p.step); set(range.value); });
  num.addEventListener("change", () => { range.value = num.value; set(num.value); });
  return row;
}

// ------------------------------------------------------------ pages
const PAGES = [["home", "⌂"], ["gameplay", "◉"], ["referee", "⚑"], ["presets", "☰"], ["settings", "⚙"], ["archive", "▦"], ["about", "ⓘ"]];

function renderNav() {
  const nav = $("#nav"); nav.replaceChildren(...PAGES.map(([id, ic]) =>
    h("button", { class: S.page === id ? "on" : "", onclick: () => go(id) }, h("span", { class: "ic" }, ic), t("nav_" + id))));
  $("#ver").textContent = "Super Version " + (S.state ? S.state.version : "");
  nav.append(flmBtn("side"));
}
async function go(p) {
  if (S.dirty.size && !confirm(t("unsaved") + " - OK?")) return;
  S.dirty.clear(); S.draft = {}; S.page = p; await refresh(); render();
}
async function refresh() {
  S.state = await api("state");
  if (S.state.found) {
    const r = await api("profiles"); S.profs = r.profiles; S.active = r.active;
    if (!S.sel || !cur()) S.sel = S.active && S.profs.find(p => p.name === S.active) ? S.active : (S.profs[0] || {}).name;
    S.hub = await api("hub");
  }
}
function render() {
  renderNav();
  const pg = $("#page"); pg.replaceChildren();
  if (S.page !== "settings" && S.page !== "about" && !S.state.found) { pg.append(h("h1", {}, t("nav_" + S.page)), h("div", { class: "note" }, t("no_folder"))); return; }
  ({ home: pHome, gameplay: pGameplay, referee: pReferee, presets: pPresets, settings: pSettings, archive: pArchive, about: pAbout })[S.page](pg);
}

function pHome(pg) {
  const s = S.state, st = s.settings || {};
  const card = (title, ...kids) => h("div", { class: "card" }, h("h3", {}, title), ...kids);
  const pill = (txt, k) => h("span", { class: "pill " + k }, txt);
  pg.append(hero(), h("p", { class: "sub" }, t("home_sub")),
    h("h2", {}, t("badges_title")), badgeRow(), h("div", { style: "height:8px" }),
    h("div", { class: "grid g3" },
      card(t("st_folder"), h("div", { class: "big" }, s.folder || "-"), pill(s.found ? "OK" : t("st_not_found"), s.found ? "ok" : "bad")),
      card(t("st_module"), s.files && s.files["ec27.lua"] ? pill(t("st_installed"), "ok") : pill(t("st_missing"), "bad"), " ",
        s.ini_has_module ? pill(t("st_in_ini"), "ok") : pill(t("st_not_in_ini"), "warn"),
        (s.old_mods_active || []).length ? h("div", { class: "note" }, t("st_old") + s.old_mods_active.join(", ")) : null),
      card(t("st_active"), h("div", { class: "big" }, S.active || st.active_profile || "-"),
        h("div", { class: "row" }, h("span", { class: "pill" }, `${S.profs.length} ${t("nav_presets")}`),
          h("span", { class: "pill " + (st.realism === "0" ? "warn" : "ok") }, t("set_realism") + ": " + (st.realism === "0" ? t("off") : t("on")))))),
    h("h2", {}, t("st_lastlog")),
    h("div", { class: "card" }, s.last_log ? h("code", {}, s.last_log) : t("st_nolog")),
    h("h2", {}, t("hub_title")),
    h("div", { class: "list" }, S.hub.length ? S.hub.map(a => h("div", { class: "item hubapp" }, h("span", { class: "nm" }, a.folder + "  ›  " + a.name),
      h("button", { class: "btn", onclick: () => api("launch", { path: a.path }).catch(fail) }, t("hub_open")))) : [h("div", { class: "note" }, t("hub_none"))]),
    h("div", { class: "note" }, t("hub_soon")));
}


// ------------------------------------------------------------ v0.2: hero + original team-colour badges
// Badges are plain colour roundels with a short code (no club crests, no logos). Silhouettes are original drawings.
const BADGES = [["RMA", "#f4f4f4", "#c9a227"], ["BAR", "#a50044", "#004d98"], ["MIL", "#d3141f", "#111111"], ["INT", "#0a4fa0", "#111111"],
  ["BVB", "#fde100", "#111111"], ["BAY", "#dc052d", "#ffffff"], ["BJK", "#111111", "#f4f4f4"], ["FB", "#fcd400", "#0b2a6b"],
  ["GS", "#c8102e", "#ffb81c"], ["TUR", "#e30a17", "#ffffff"], ["BRA", "#ffdc02", "#009b3a"], ["ARG", "#74acdf", "#ffffff"],
  ["FRA", "#0a2e8c", "#ef4135"], ["NED", "#ff7a00", "#1d2b6b"]];
function svgEl(html) { const d = document.createElement("span"); d.innerHTML = html; return d.firstElementChild; }
function badge([code, c1, c2]) {
  const id = "g" + code;
  return h("div", { class: "bdg", title: code }, svgEl(`<svg viewBox="0 0 60 60" aria-label="${code}"><defs><linearGradient id="${id}" x1="0" x2="1" y1="0" y2="0">` +
    `<stop offset="0" stop-color="${c1}"/><stop offset=".5" stop-color="${c1}"/><stop offset=".5" stop-color="${c2}"/><stop offset="1" stop-color="${c2}"/></linearGradient></defs>` +
    `<circle cx="30" cy="30" r="27" fill="url(#${id})" stroke="#fff" stroke-width="2.5"/><circle cx="30" cy="30" r="21" fill="none" stroke="#0006" stroke-width="1.2"/>` +
    `<rect x="8" y="21" width="44" height="18" rx="9" fill="#0a0e18" fill-opacity=".82"/><text x="30" y="34.5" text-anchor="middle" font-family="Segoe UI,Arial" font-weight="800" font-size="${code.length > 2 ? 12.5 : 14}" fill="#fff">${code}</text></svg>`), h("span", {}, code));
}
const badgeRow = () => h("div", { class: "badges" }, BADGES.map(badge));
// FLMarkt (career / transfers / season stats app) - one big button on the home hero and in the side bar
const flmApp = () => (S.hub || []).find(x => /^flmarkt\.exe$/i.test(x.name));
function flmBtn(where) {
  const app = flmApp();
  const b = h("button", { class: "flm " + where + (app ? "" : " off"), title: app ? app.path : t("flm_missing"),
    onclick: () => { if (app) api("launch", { path: app.path }).then(() => toast("FLMarkt")).catch(fail); else toast(t("flm_missing")); } },
    h("span", { class: "flmi" }, "\u25B6"), h("span", { class: "flmt" }, t("flm_open")), where === "hero" ? h("span", { class: "flms" }, t("flm_sub")) : "");
  return b;
}
function hero() {
  const fig = svgEl(`<svg class="fig" viewBox="0 0 330 215" aria-hidden="true"><defs><linearGradient id="hf1" x1="0" x2="1"><stop offset="0" stop-color="#ffc83d"/><stop offset="1" stop-color="#ff4d8d"/></linearGradient>` +
    `<linearGradient id="hf2" x1="0" x2="1"><stop offset="0" stop-color="#22e6c9"/><stop offset="1" stop-color="#4cc9ff"/></linearGradient></defs>` +
    `<g stroke-linecap="round" stroke-linejoin="round" fill="none">` +
    `<g stroke="url(#hf1)" stroke-width="15"><circle cx="92" cy="52" r="15" fill="url(#hf1)" stroke="none"/><path d="M92 74 L100 118 M96 88 L64 104 M96 88 L128 70 M100 118 L72 158 L56 200 M100 118 L140 140 L172 128"/></g>` +
    `<g stroke="url(#hf2)" stroke-width="15"><circle cx="248" cy="46" r="15" fill="url(#hf2)" stroke="none"/><path d="M248 68 L246 118 M247 82 L218 44 M247 82 L282 42 M246 118 L226 160 L220 202 M246 118 L270 160 L286 200"/></g>` +
    `<circle cx="196" cy="168" r="17" fill="#fff" stroke="#0b1020" stroke-width="3"/><path d="M196 156 l9 6 -3 11 h-12 l-3 -11z" fill="#0b1020" stroke="none"/></g></svg>`);
  return h("div", { class: "hero" }, h("h1", {}, "EC 27 SUPER VERSION"), h("div", { class: "by" }, "EC27 Gameplay Studio by Emre Cakir"), h("div", { class: "tag" }, t("hero_tag")), flmBtn("hero"), fig);
}

async function pArchive(pg) {
  pg.append(h("h1", {}, t("arch_title")), h("p", { class: "sub" }, t("arch_sub")));
  let d = { careers: [] };
  try { d = await api("archive"); } catch (e) { fail(e); }
  if (S.page !== "archive") return;
  const cs = d.careers || [];
  pg.append(h("div", { class: "card where" },
    h("h2", {}, t("arch_where_t")),
    h("p", {}, t("arch_where_d")),
    h("div", { class: "row" }, h("span", { class: "k" }, t("arch_folder") + ":"), h("code", { class: "path" }, d.folder || ""),
      d.folder_exists ? h("button", { class: "btn", onclick: () => api("open_archive", {}).catch(fail) }, t("arch_open")) : h("span", { class: "pill" }, t("arch_notyet"))),
    h("p", { class: "hint" }, t("arch_where_f"))));
  if (!cs.length) { pg.append(h("div", { class: "note" }, t("arch_none"))); return; }
  for (const c of cs) {
    const act = c.id === d.active;
    pg.append(h("div", { class: "card arch-c" },
      h("div", { class: "hd" }, h("b", { class: "big" }, t("arch_career") + " " + c.id.replace(/^c/, "#")), act ? h("span", { class: "pill gold" }, t("arch_active")) : null,
        h("span", { class: "pill" }, t("arch_since") + ": " + c.tracking_since), h("span", { class: "pill" }, t("arch_last") + ": " + c.last_game_date)),
      h("table", { class: "tb" }, h("thead", {}, h("tr", {}, h("th", {}, t("arch_season")), h("th", {}, t("arch_played")), h("th", {}, ""))),
        h("tbody", {}, (c.seasons || []).slice().reverse().map(se => h("tr", {}, h("td", {}, se.label + "  (" + se.first + " → " + se.last + ")"), h("td", {}, String(se.played)),
          h("td", {}, h("span", { class: "pill " + (se.complete ? "ok" : "warn") }, se.complete ? t("arch_done") : t("arch_live")), " ", se.sealed ? h("span", { class: "pill" }, t("arch_sealed")) : null)))))));
  }
}

function presetPicker(onpick) {
  const sel = h("select", { onchange: e => { if (S.dirty.size && !confirm(t("unsaved") + " - OK?")) { e.target.value = S.sel; return; } S.dirty.clear(); S.sel = e.target.value; onpick(); } },
    S.profs.map(p => h("option", { value: p.name, selected: p.name === S.sel }, p.name + (p.name === S.active ? "  ★" : ""))));
  return sel;
}

function pGameplay(pg) {
  const p = cur(); if (!p) return;
  const d = draftOf(p);
  const bar = h("div", { class: "bar row" }, h("h1", { style: "margin:0" }, t("nav_gameplay")), h("span", { class: "sp" }),
    presetPicker(() => render()),
    h("button", { class: "btn", onclick: () => api("profile", { op: "activate", name: p.name }).then(() => { toast(t("is_active") + ": " + p.name); return refresh().then(render); }).catch(fail) }, t("set_active")),
    h("button", { class: "btn", onclick: () => { S.dirty.clear(); delete S.draft[p.name]; render(); } }, t("revert")),
    h("button", { class: "btn pri", onclick: () => api("profile", { op: "save", name: p.name, gp: d.gp, adv: d.adv }).then(async () => { S.dirty.clear(); S.draft = {}; await refresh(); render(); toast(t("saved")); }).catch(fail) }, t("save")));
  pg.append(bar);
  const groups = {};
  for (const prm of S.cat.gameplay) (groups[prm.group] = groups[prm.group] || []).push(prm);
  for (const g of Object.keys(S.cat.groups)) {
    if (!groups[g]) continue;
    pg.append(h("div", { class: "card grp" }, h("div", { class: "hd" }, L(S.cat.groups[g])),
      groups[g].map(prm => paramRow(prm, prm.section === "adv" ? d.adv : d.gp, prm.section, null))));
    pg.append(h("div", { style: "height:12px" }));
  }
}

function pReferee(pg) {
  const p = cur(); if (!p) return;
  const st = S.state.settings || {};
  const d = draftOf(p);
  const own = !!d.ref && S.refScope === "preset";
  const globalRef = {}; for (const k of Object.keys(st)) if (k.startsWith("ref_")) globalRef[k.slice(4)] = st[k];
  const store = own ? d.ref : (S.refScope === "global" ? (S._gdraft = S._gdraft || { ...globalRef }) : null);
  const bar = h("div", { class: "bar row" }, h("h1", { style: "margin:0" }, t("nav_referee")), h("span", { class: "sp" }),
    presetPicker(() => { S._gdraft = null; render(); }),
    h("select", { onchange: e => { S.refScope = e.target.value; S._gdraft = null; render(); } },
      h("option", { value: "preset", selected: S.refScope === "preset" }, t("ref_scope") + ": " + t("ref_scope_preset")),
      h("option", { value: "global", selected: S.refScope === "global" }, t("ref_scope") + ": " + t("ref_scope_global"))),
    h("button", { class: "btn pri", disabled: !store, onclick: saveRef }, t("save")));
  pg.append(bar);
  if (S.refScope === "preset" && !d.ref) {
    pg.append(h("div", { class: "note" }, t("ref_uses_global")),
      h("button", { class: "btn", onclick: () => { d.ref = { mode: globalRef.mode || "REALISTIC", foul_thresh: globalRef.foul_thresh || "0.330", yellow_prob: globalRef.yellow_prob || "1050", red_prob: globalRef.red_prob || "1000", foul_severity: globalRef.foul_severity || "110", h40: globalRef.h40 || "40", a40: globalRef.a40 || "40", h60: globalRef.h60 || "60", a60: globalRef.a60 || "60", drunk_interval: globalRef.drunk_interval || "12" }; S.dirty.add("ref:*"); render(); } }, t("ref_create")));
    return;
  }
  pg.append(h("h2", {}, t("ref_mode")));
  const modes = h("div", { class: "modes" });
  for (const m of Object.keys(S.cat.modes)) {
    const info = S.cat.modes[m][S.lang] || S.cat.modes[m].en;
    modes.append(h("div", { class: "mode" + ((store.mode || "").toUpperCase() === m ? " on" : ""), onclick: () => { store.mode = m; S.dirty.add("ref:mode"); render(); } },
      h("b", {}, info[0]), h("span", {}, info[1])));
  }
  pg.append(modes, h("div", { class: "note" }, t("ref_custom_hint")), h("div", { style: "height:8px" }));
  pg.append(h("div", { class: "card grp" }, S.cat.referee.map(prm => paramRow(prm, store, "ref", null))));
  if (own) pg.append(h("div", { class: "row", style: "margin-top:14px" }, h("button", { class: "btn dng", onclick: () => { d.ref = null; S.dirty.add("ref:*"); render(); } }, t("ref_remove"))));
  async function saveRef() {
    try {
      if (S.refScope === "global") {
        const kv = {}; for (const [k, v] of Object.entries(store)) kv["ref_" + k] = v;
        await api("settings", kv);
      } else await api("profile", { op: "save", name: p.name, ref: d.ref });
      S.dirty.clear(); S.draft = {}; S._gdraft = null; await refresh(); render(); toast(t("saved"));
    } catch (e) { fail(e); }
  }
}

function pPresets(pg) {
  pg.append(h("h1", {}, t("nav_presets")), h("p", { class: "sub" }, S.profs.length + " " + t("nav_presets")));
  const ask = (msg, def) => { const v = prompt(msg, def || ""); return v && v.trim(); };
  const act = (body) => api("profile", body).then(async () => { await refresh(); render(); }).catch(fail);
  pg.append(h("div", { class: "row", style: "margin-bottom:14px" },
    h("button", { class: "btn pri", onclick: () => { const n = ask(t("pr_name")); if (n) { const src = (cur() || S.profs[0]).name; act({ op: "clone", name: src, new: n }).then(() => { S.sel = n; }); } } }, "+ " + t("pr_new"))));
  pg.append(h("div", { class: "list" }, S.profs.map(p => h("div", { class: "item" + (p.name === S.active ? " act" : "") },
    h("span", { class: "nm" }, p.name + (p.name === S.active ? "  ★" : "")),
    p.ref ? h("span", { class: "pill" }, t("pr_has_ref")) : null, h("span", { class: "sp" }),
    h("button", { class: "btn", onclick: () => api("profile", { op: "activate", name: p.name }).then(async () => { await refresh(); render(); }).catch(fail) }, t("set_active")),
    h("button", { class: "btn", onclick: () => { const n = ask(t("pr_name"), p.name + "_COPY"); if (n) act({ op: "clone", name: p.name, new: n }); } }, t("pr_clone")),
    h("button", { class: "btn", onclick: () => { const n = ask(t("pr_name"), p.name); if (n && n !== p.name) act({ op: "rename", name: p.name, new: n }); } }, t("pr_rename")),
    h("button", { class: "btn dng", onclick: () => { if (confirm(t("pr_confirm_del"))) act({ op: "delete", name: p.name }); } }, t("pr_delete"))))));
}

function pSettings(pg) {
  const st = (S.state && S.state.settings) || {};
  const langSel = (cur, fn) => h("select", { onchange: e => fn(e.target.value) }, LANGS.map(([c, n]) => h("option", { value: c, selected: c === cur }, n)));
  const row = (label, ...c) => h("div", { class: "card" }, h("h3", {}, label), h("div", { class: "row" }, ...c));
  const path = h("input", { type: "text", style: "flex:1;min-width:320px", value: (S.state && S.state.folder) || "" });
  pg.append(h("h1", {}, t("nav_settings")), h("div", { class: "grid g2" },
    row(t("set_ui_lang"), langSel(S.lang, async v => { S.lang = v; await loadLang(); api("ui_lang", { lang: v }); render(); })),
    row(t("set_game_lang"), langSel(st.lang || "tr", v => api("settings", { lang: v }).then(() => { toast(t("saved")); return refresh().then(render); }).catch(fail))),
    row(t("set_charset"), h("select", { onchange: e => api("settings", { charset: e.target.value }).then(() => toast(t("saved"))).catch(fail) },
      h("option", { value: "ascii", selected: (st.charset || "ascii") === "ascii" }, t("cs_ascii")),
      h("option", { value: "utf8", selected: st.charset === "utf8" }, t("cs_utf8")))),
    h("div", { class: "card" }, h("h3", {}, t("set_realism")),
      h("div", { class: "row" }, h("select", { onchange: e => api("settings", { realism: e.target.value }).then(() => { toast(t("saved")); return refresh(); }).catch(fail) },
        h("option", { value: "1", selected: st.realism !== "0" }, t("on")), h("option", { value: "0", selected: st.realism === "0" }, t("off"))),
        h("button", { class: "info", onclick: () => showInfo({ name: S.cat.realism.name, desc: S.cat.realism.desc, up: {}, down: {}, step: 1, game: "realism-score.lua (embedded)" }, st.realism === "0" ? 0 : 1, null) }, "i")),
      h("p", { class: "sub", style: "margin:8px 0 0" }, L(S.cat.realism.desc)))),
    h("h2", {}, t("set_folder")),
    h("div", { class: "card" }, h("p", { class: "sub" }, t("set_folder_hint")), h("div", { class: "row" }, path,
      h("button", { class: "btn pri", onclick: () => api("folder", { path: path.value }).then(async () => { toast(t("folder_ok")); await refresh(); render(); }).catch(fail) }, t("apply")))));
}

function pAbout(pg) {
  pg.append(h("h1", {}, t("nav_about")), h("div", { class: "card" },
    h("p", {}, t("about_text")), h("div", { class: "note" }, t("about_coexist")),
    h("p", { class: "sub" }, "Super Version " + (S.state ? S.state.version : "") + " · EC27 Gameplay Studio by Emre Cakir")),
    h("h2", {}, t("credits_title")), h("div", { class: "card" }, h("p", {}, t("credits_text")),
      h("p", { class: "sub" }, "Emre Çakır · Claude (Anthropic) · + other AI assistants")));
}

// ------------------------------------------------------------ boot
async function loadLang() { S.ui = await (await fetch("/i18n/" + S.lang + ".json")).json(); }
async function boot() {
  S.cat = await (await fetch("/catalog.json")).json();
  const st0 = await api("state"); S.lang = st0.ui_lang || "tr";
  await loadLang(); await refresh(); render();
  setInterval(() => api("ping").catch(() => {}), 4000);
}
boot().catch(e => { document.body.append(h("pre", { style: "color:#f66;padding:20px" }, "Studio error: " + e.message)); });
