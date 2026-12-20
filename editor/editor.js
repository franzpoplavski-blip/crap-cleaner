/* CrapCleaner config editor – browser part. The server is ConfigEditor.ps1.
   All texts come from the server (lang\*.psd1, keys "ed.*") in S.ui. */
(function () {
  'use strict';

  const token = new URLSearchParams(location.search).get('t') || '';
  let S = null;            // state from the server: lang, ui, schema, stamp, hasComments, error, ...
  let cfg = null;          // working copy of config.json
  let baseline = '';       // text when loaded or last saved (for "unsaved")
  let current = decodeURIComponent((location.hash || '#General').slice(1));
  let errors = [], warnings = [];
  let banner = null;       // { kind: 'err'|'warn'|'ok', nodes: [...] }
  let finished = false;
  const bad = new Set();   // fields with invalid input

  // ------------------------------------------------------------ Helpers --
  const $ = id => document.getElementById(id);
  const isObj = v => v !== null && typeof v === 'object' && !Array.isArray(v);
  const isPrim = v => v === null || typeof v !== 'object';
  const clone = v => (v === undefined ? undefined : JSON.parse(JSON.stringify(v)));
  const asList = v => (Array.isArray(v) ? v : (v === null || v === undefined || v === '' ? [] : [v]));

  // Localized text: t('key', arg0, arg1) fills {0}, {1}
  function t(key) {
    const args = Array.prototype.slice.call(arguments, 1);
    const s = S && S.ui && S.ui[key] !== undefined ? S.ui[key] : key;
    return s.replace(/\{(\d+)\}/g, (m, i) => (args[i] !== undefined ? String(args[i]) : m));
  }
  const lang = () => (S && S.lang) || 'en';
  const docUrl = page => '/docs/' + lang() + '/' + page;

  function el(tag, props, children) {
    const e = document.createElement(tag);
    if (props) {
      for (const [k, v] of Object.entries(props)) {
        if (v === null || v === undefined) continue;
        if (v === false) { if (k in e) e[k] = false; continue; }
        if (k === 'class') e.className = v;
        else if (k === 'text') e.textContent = v;
        else if (k.startsWith('on')) e.addEventListener(k.slice(2), v);
        else if (k in e) e[k] = v;
        else e.setAttribute(k, v === true ? '' : v);
      }
    }
    for (const c of [].concat(children === undefined ? [] : children)) {
      if (c === null || c === undefined || c === false) continue;
      e.append(c.nodeType ? c : document.createTextNode(String(c)));
    }
    return e;
  }

  async function api(method, path, body) {
    try {
      const r = await fetch('/api/' + path, {
        method, headers: { 'X-Token': token, 'Content-Type': 'application/json' },
        body: body === undefined ? undefined : JSON.stringify(body)
      });
      let data = {};
      try { data = await r.json(); } catch (e) { /* empty */ }
      return { status: r.status, data };
    } catch (e) {
      // no texts from the server available - say it in both languages
      return { status: 0, data: { error: 'No connection to the config editor. Is the editor window still running? / Keine Verbindung zum Config-Editor. Läuft das Fenster mit dem Editor noch?' } };
    }
  }

  // Static texts of index.html (data-t = key without "ed.") and language-dependent links
  function applyStaticTexts() {
    document.documentElement.lang = lang();
    document.title = t('title') + ' – CrapCleaner';
    document.querySelectorAll('[data-t]').forEach(n => { n.textContent = t(n.getAttribute('data-t')); });
    $('brand').href = docUrl('index.html');
    $('helpLink').href = docUrl('config-editor.html');
  }

  // --------------------------------------------------------- JSON output --
  function inlineVal(v) {
    if (Array.isArray(v)) return v.length ? '[ ' + v.map(inlineVal).join(', ') + ' ]' : '[]';
    if (isObj(v)) {
      const k = Object.keys(v).filter(x => v[x] !== undefined);
      return k.length ? '{ ' + k.map(x => JSON.stringify(x) + ': ' + inlineVal(v[x])).join(', ') + ' }' : '{}';
    }
    return JSON.stringify(v);
  }

  // Objects on several lines, short lists and flat list entries (temp.Folders) on one line
  function fmt(v, ind) {
    ind = ind || '';
    const ind2 = ind + '  ';
    if (Array.isArray(v)) {
      if (!v.length) return '[]';
      const one = inlineVal(v);
      if (v.every(isPrim) && one.length + ind.length <= 100) return one;
      return '[\n' + v.map(x => {
        const flat = isObj(x) && !Object.values(x).some(isObj);
        return ind2 + (flat && inlineVal(x).length + ind2.length <= 170 ? inlineVal(x) : fmt(x, ind2));
      }).join(',\n') + '\n' + ind + ']';
    }
    if (isObj(v)) {
      const keys = Object.keys(v).filter(k => v[k] !== undefined);
      if (!keys.length) return '{}';
      return '{\n' + keys.map(k => ind2 + JSON.stringify(k) + ': ' + fmt(v[k], ind2)).join(',\n') + '\n' + ind + '}';
    }
    return JSON.stringify(v);
  }

  // --------------------------------------------------------- Data access --
  const sections = () => (S ? S.schema : []);
  const findSec = id => sections().find(s => s.Id === id);

  function secObj(sec, create) {
    let parent = cfg;
    if (sec.Kind === 'module') {
      if (!isObj(cfg.Modules)) { if (!create) return null; cfg.Modules = {}; }
      parent = cfg.Modules;
    }
    if (!isObj(parent[sec.Id])) { if (!create) return null; parent[sec.Id] = {}; }
    return parent[sec.Id];
  }

  function defaultOf(opt) {
    if (opt.Type === 'map') {
      const m = {};
      for (const k of asList(opt.Keys)) m[k] = opt.Default !== false;
      return m;
    }
    if (opt.Type === 'list' || opt.Type === 'folders') return clone(asList(opt.Default));
    return clone(opt.Default);
  }

  function getVal(sec, opt) {
    const o = secObj(sec, false);
    const d = defaultOf(opt);
    if (!o || o[opt.Name] === undefined || o[opt.Name] === null) return d;
    const v = o[opt.Name];
    if (opt.Type === 'map' && isObj(v)) return Object.assign(d, v);
    if (opt.Type === 'list') return asList(v);
    if (opt.Type === 'folders') return asList(v).map(f => (typeof f === 'string' ? { Path: f } : f));
    return v;
  }

  function setVal(sec, name, value) { secObj(sec, true)[name] = value; changed(); }

  function getEnabled(sec) {
    const o = secObj(sec, false);
    return o && typeof o.Enabled === 'boolean' ? o.Enabled : !!sec.Default;
  }

  // One entry of temp.Folders in a fixed order, default values left out
  function normFolder(f) {
    const out = {};
    if (f.Label) out.Label = f.Label;
    out.Path = f.Path || '';
    const pat = asList(f.Pattern).filter(p => p && p !== '*');
    if (pat.length === 1) out.Pattern = pat[0]; else if (pat.length > 1) out.Pattern = pat;
    if (typeof f.MinAgeHours === 'number') out.MinAgeHours = f.MinAgeHours;
    if (f.Recurse === false) out.Recurse = false;
    if (f.Enabled === false) out.Enabled = false;
    for (const k of Object.keys(f)) if (!(k in out) && !['Label', 'Path', 'Pattern', 'MinAgeHours', 'Recurse', 'Enabled'].includes(k)) out[k] = f[k];
    return out;
  }

  function outVal(sec, opt) {
    const v = getVal(sec, opt);
    if (opt.Type === 'folders') return v.map(normFolder);
    if (opt.Type === 'map') {
      const o = {};
      for (const k of asList(opt.Keys)) o[k] = v[k];
      for (const k of Object.keys(v)) if (!(k in o)) o[k] = v[k];
      return o;
    }
    return v;
  }

  function buildSection(sec) {
    const src = secObj(sec, false) || {};
    const out = {};
    if (sec.Kind === 'module') out.Enabled = getEnabled(sec);   // must be the first entry (Save-ModuleSelection)
    for (const opt of asList(sec.Options)) out[opt.Name] = outVal(sec, opt);
    for (const k of Object.keys(src)) if (!(k in out)) out[k] = src[k];
    return out;
  }

  // Whole file in a fixed order; unknown entries are kept
  function build() {
    const out = {};
    const mods = isObj(cfg.Modules) ? cfg.Modules : {};
    for (const sec of sections()) {
      if (sec.Kind === 'module') {
        if (!out.Modules) out.Modules = {};
        out.Modules[sec.Id] = buildSection(sec);
      } else {
        out[sec.Id] = buildSection(sec);
      }
    }
    if (Object.keys(mods).length && !out.Modules) out.Modules = {};
    for (const k of Object.keys(mods)) if (!(k in out.Modules)) out.Modules[k] = mods[k];
    const final = {};
    for (const k of ['General', 'Modules', 'ProjectCleaner']) if (k in out) final[k] = out[k];
    for (const k of Object.keys(out)) if (!(k in final)) final[k] = out[k];
    for (const k of Object.keys(cfg)) if (!(k in final)) final[k] = cfg[k];
    return final;
  }

  const currentText = () => fmt(build()) + '\n';
  const isDirty = () => !!cfg && currentText() !== baseline;

  // ------------------------------------------------------------- Display --
  function changed() { updateToolbar(); renderNav(); }

  function updateToolbar() {
    const st = $('status');
    const dirty = isDirty();
    $('btnSave').disabled = !cfg || !!(S && S.error && !S.configText);
    if (!cfg) return;
    if (bad.size) { st.textContent = t('statusInvalid'); st.className = 'status dirty'; }
    else if (dirty) { st.textContent = t('statusDirty'); st.className = 'status dirty'; }
    else { st.textContent = t('statusSaved'); st.className = 'status'; }
  }

  const msgsFor = (list, secId) => list.filter(m => m.Section === secId);

  function renderNav() {
    const nav = $('navlist');
    nav.textContent = '';
    const groups = [
      { t: null, l: sections().filter(s => s.Kind === 'general') },
      { t: t('groupModules'), l: sections().filter(s => s.Kind === 'module') },
      { t: t('groupTools'), l: sections().filter(s => s.Kind === 'tool') }
    ];
    for (const g of groups) {
      if (!g.l.length) continue;
      if (g.t) nav.append(el('div', { class: 'navgroup', text: g.t }));
      for (const s of g.l) {
        const dotCls = s.Kind === 'module' ? (getEnabled(s) ? 'dot on' : 'dot') : 'dot none';
        const nErr = msgsFor(errors, s.Id).length;
        nav.append(el('a', {
          class: s.Id === current ? 'active' : '', href: '#' + encodeURIComponent(s.Id),
          title: s.Kind === 'module' ? (getEnabled(s) ? t('navChecked') : t('navUnchecked')) : '',
          onclick: ev => { ev.preventDefault(); show(s.Id); }
        }, [el('span', { class: dotCls }), s.Name, nErr ? el('span', { class: 'badge', text: '!' }) : null]));
      }
    }
  }

  function show(id) {
    if (!findSec(id)) return;
    current = id;
    history.replaceState(null, '', '#' + encodeURIComponent(id));
    renderNav();
    renderContent();
    window.scrollTo(0, 0);
  }

  function renderMessages() {
    const box = $('messages');
    box.textContent = '';
    if (banner) box.append(el('div', { class: 'msgbox ' + (banner.kind === 'err' ? '' : banner.kind) }, banner.nodes));
    const all = errors.map(m => ({ m, e: true })).concat(warnings.map(m => ({ m, e: false })));
    if (!all.length) return;
    const ul = el('ul');
    for (const { m, e } of all) {
      const sec = findSec(m.Section);
      ul.append(el('li', {}, [
        e ? t('msgError') : t('msgNote'),
        el('a', { text: (sec ? sec.Name : m.Section) + (m.Option ? ' › ' + m.Option : ''), onclick: () => show(m.Section) }),
        ' – ' + m.Message
      ]));
    }
    box.append(el('div', { class: 'msgbox' + (errors.length ? '' : ' warn') },
      [errors.length ? t('notSaved') : t('savedCheck'), ul]));
  }

  function wikiLink(help, text) {
    return el('a', { href: docUrl(help), target: '_blank', rel: 'noopener', text: text || t('inWiki') });
  }

  function defaultText(opt) {
    const d = defaultOf(opt);
    switch (opt.Type) {
      case 'bool': return d ? t('on') : t('off');
      case 'string': return d ? d : t('empty');
      case 'choice': { const c = asList(opt.Choices).find(x => x.Value === d); return c ? c.Label : String(d); }
      case 'list': return d.length ? d.join(', ') : t('empty');
      case 'map': return opt.Default === false ? t('allOff') : t('allOn');
      case 'folders': return null;
      default: return String(d);
    }
  }

  function renderContent() {
    const c = $('content');
    c.textContent = '';
    renderMessages();
    if (!S) return;
    if (S.error && !S.configText) {
      c.append(el('h1', { text: t('cannotEdit') }), el('div', { class: 'msgbox', text: S.error }));
      return;
    }
    const sec = findSec(current) || sections()[0];
    current = sec.Id;

    c.append(el('div', { class: 'sechead' }, [el('h1', { text: sec.Name }), el('span', { class: 'wiki' }, wikiLink(sec.Help))]));
    if (sec.Description) c.append(el('div', { class: 'desc', text: sec.Description }));
    if (sec.Kind === 'module') {
      c.append(el('div', { class: 'tags' }, [
        el('span', { class: 'tag', text: 'ID: ' + sec.Id }),
        el('span', { class: 'tag', text: sec.RequiresAdmin ? t('tagAdmin') : t('tagNoAdmin') }),
        el('span', { class: 'tag', text: t('tagFactory', sec.Default ? t('on') : t('off')) })
      ]));
      if (sec.Warning) c.append(el('div', { class: 'note', text: sec.Warning }));
      c.append(el('div', { class: 'opt enabled' }, [
        el('div', { class: 'lbl' }, [el('span', { class: 'name' }, el('code', { text: 'Enabled' })), t('enabledLabel')]),
        el('label', { class: 'chk' }, [
          el('input', { type: 'checkbox', checked: getEnabled(sec), onchange: ev => setVal(sec, 'Enabled', ev.target.checked) }), t('checked')])
      ]));
    }
    const opts = asList(sec.Options);
    if (!opts.length) c.append(el('p', { class: 'hint', text: t('noOptions') }));
    for (const opt of opts) c.append(renderOption(sec, opt));
  }

  function renderOption(sec, opt) {
    const key = sec.Id + '.' + opt.Name;
    const optErrs = errors.filter(m => m.Section === sec.Id && m.Option === opt.Name);
    const row = el('div', { class: 'opt' + (opt.Type === 'folders' ? ' wide' : '') + (optErrs.length || bad.has(key) ? ' invalid' : '') });
    const dt = defaultText(opt);
    row.append(el('div', { class: 'lbl' }, [
      el('span', { class: 'name' }, [el('code', { text: opt.Name }), opt.Help ? el('a', { class: 'q', href: docUrl(opt.Help), target: '_blank', rel: 'noopener', text: t('optHelp') }) : null]),
      opt.Label || '',
      dt !== null ? el('div', { class: 'hint', text: t('default', dt) }) : null
    ]));
    const v = getVal(sec, opt);
    let danger = null;

    switch (opt.Type) {
      case 'bool': {
        if (opt.Danger) danger = el('div', { class: 'danger', text: '⚠ ' + opt.Danger, hidden: !v });
        row.append(el('label', { class: 'chk' }, [el('input', {
          type: 'checkbox', checked: !!v,
          onchange: ev => { setVal(sec, opt.Name, ev.target.checked); if (danger) danger.hidden = !ev.target.checked; }
        }), t('on')]));
        break;
      }
      case 'int': {
        const inp = el('input', { type: 'number', value: String(v), step: '1' });
        if (opt.Min !== null && opt.Min !== undefined) inp.min = opt.Min;
        if (opt.Max !== null && opt.Max !== undefined) inp.max = opt.Max;
        inp.addEventListener('input', () => {
          const s = inp.value.trim();
          const n = Number(s);
          const ok = /^-?\d+$/.test(s) && (opt.Min === null || opt.Min === undefined || n >= opt.Min) && (opt.Max === null || opt.Max === undefined || n <= opt.Max);
          inp.classList.toggle('invalid', !ok);
          if (ok) { bad.delete(key); setVal(sec, opt.Name, n); } else { bad.add(key); changed(); }
        });
        const range = [opt.Min !== null && opt.Min !== undefined ? t('from', opt.Min) : '', opt.Max !== null && opt.Max !== undefined ? t('to', opt.Max) : ''].filter(Boolean).join(' ');
        row.append(el('div', {}, [inp, range ? el('div', { class: 'hint', text: t('intHint', range) }) : null]));
        break;
      }
      case 'string':
        row.append(el('input', { type: 'text', value: v === null || v === undefined ? '' : String(v), oninput: ev => setVal(sec, opt.Name, ev.target.value) }));
        break;
      case 'choice': {
        const sel = el('select', { onchange: ev => setVal(sec, opt.Name, ev.target.value) },
          asList(opt.Choices).map(c => el('option', { value: c.Value, text: c.Label, selected: c.Value === v })));
        row.append(sel);
        break;
      }
      case 'list': {
        const ta = el('textarea', { value: asList(v).join('\n'), rows: Math.max(3, asList(v).length + 1), spellcheck: false });
        ta.addEventListener('input', () => setVal(sec, opt.Name, ta.value.split(/\r?\n/).map(s => s.trim()).filter(Boolean)));
        const hint = t('listHint') + (opt.CheckPaths ? t('listPathHint') : '');
        row.append(el('div', {}, [ta, el('div', { class: 'hint', text: hint })]));
        break;
      }
      case 'map': {
        const grid = el('div', { class: 'mapgrid' });
        for (const k of Object.keys(v)) {
          grid.append(el('label', { class: 'chk' }, [el('input', {
            type: 'checkbox', checked: !!v[k],
            onchange: ev => { const m = getVal(sec, opt); m[k] = ev.target.checked; setVal(sec, opt.Name, m); }
          }), k]));
        }
        row.append(grid);
        break;
      }
      case 'folders':
        row.append(renderFolders(sec, opt));
        break;
      default:
        row.append(el('div', { class: 'hint', text: t('unknownType', opt.Type) }));
    }
    if (danger) row.append(danger);
    for (const m of optErrs) row.append(el('div', { class: 'err', text: m.Message }));
    return row;
  }

  function renderFolders(sec, opt) {
    const wrap = el('div', {});
    const list = getVal(sec, opt);
    setValSilent(sec, opt.Name, list);   // turn the short form "path" into objects without redrawing
    const ageOpt = asList(sec.Options).find(o => o.Name === 'MinAgeHours');
    const defAge = ageOpt ? getVal(sec, ageOpt) : 24;
    const box = el('div', { class: 'folders' });
    const redraw = () => { changed(); renderContent(); };

    list.forEach((f, i) => {
      const fk = sec.Id + '.' + opt.Name + '.' + i;
      const card = el('div', { class: 'fcard' + (f.Enabled === false ? ' off' : '') });
      const field = (label, input, cls) => el('div', { class: cls || '' }, [el('label', { class: 'f', text: label }), input]);

      const path = el('input', { type: 'text', value: f.Path || '', placeholder: t('phPath'), spellcheck: false });
      path.addEventListener('input', () => { f.Path = path.value.trim(); path.classList.toggle('invalid', !f.Path); changed(); });
      if (!f.Path) path.classList.add('invalid');

      const label = el('input', { type: 'text', value: f.Label || '', placeholder: t('phLabel') });
      label.addEventListener('input', () => { if (label.value.trim()) f.Label = label.value.trim(); else delete f.Label; changed(); });

      const pat = el('input', { type: 'text', value: asList(f.Pattern).join(', '), placeholder: t('phPattern'), spellcheck: false });
      pat.addEventListener('input', () => {
        const p = pat.value.split(/[,;]/).map(s => s.trim()).filter(Boolean);
        if (p.length) f.Pattern = p; else delete f.Pattern;
        changed();
      });

      const age = el('input', { type: 'number', min: 0, step: '1', value: typeof f.MinAgeHours === 'number' ? String(f.MinAgeHours) : '', placeholder: t('phAge', defAge) });
      age.addEventListener('input', () => {
        const s = age.value.trim();
        if (s === '') { delete f.MinAgeHours; bad.delete(fk); age.classList.remove('invalid'); }
        else if (/^\d+$/.test(s)) { f.MinAgeHours = Number(s); bad.delete(fk); age.classList.remove('invalid'); }
        else { bad.add(fk); age.classList.add('invalid'); }
        changed();
      });

      const en = el('input', { type: 'checkbox', checked: f.Enabled !== false });
      en.addEventListener('change', () => { if (en.checked) delete f.Enabled; else f.Enabled = false; card.classList.toggle('off', !en.checked); changed(); });
      const rec = el('input', { type: 'checkbox', checked: f.Recurse !== false });
      rec.addEventListener('change', () => { if (rec.checked) delete f.Recurse; else f.Recurse = false; changed(); });

      const move = d => { const j = i + d; if (j < 0 || j >= list.length) return; [list[i], list[j]] = [list[j], list[i]]; redraw(); };
      card.append(
        field(t('fPath'), path, 'full'),
        field(t('fLabel'), label),
        field(t('fPattern'), pat),
        field(t('fAge'), age),
        el('div', { class: 'row' }, [
          el('label', { class: 'chk' }, [en, t('fActive')]),
          el('label', { class: 'chk' }, [rec, t('fRecurse')]),
          el('span', { class: 'spacer' }),
          el('button', { class: 'btn small', type: 'button', text: '↑', title: t('moveUp'), disabled: i === 0, onclick: () => move(-1) }),
          el('button', { class: 'btn small', type: 'button', text: '↓', title: t('moveDown'), disabled: i === list.length - 1, onclick: () => move(1) }),
          el('button', { class: 'btn small danger', type: 'button', text: t('remove'), onclick: () => { list.splice(i, 1); clearBadPrefix(sec.Id + '.' + opt.Name + '.'); redraw(); } })
        ]));
      box.append(card);
    });
    if (!list.length) box.append(el('p', { class: 'hint', text: t('noFolders') }));

    const sel = el('select', {}, [el('option', { value: '', text: t('fromTemplate') })]);
    asList(opt.Templates).forEach((tp, i) => sel.append(el('option', { value: String(i), text: tp.Label + '  –  ' + tp.Path })));
    sel.addEventListener('change', () => {
      if (sel.value === '') return;
      const tp = clone(asList(opt.Templates)[Number(sel.value)]);
      if (tp.Pattern !== undefined) tp.Pattern = asList(tp.Pattern);
      list.push(tp);
      redraw();
    });
    wrap.append(box, el('div', { class: 'fadd' }, [
      el('button', { class: 'btn', type: 'button', text: t('addFolder'), onclick: () => { list.push({ Label: '', Path: '' }); redraw(); } }),
      asList(opt.Templates).length ? sel : null,
      el('span', { class: 'hint' }, [t('placeholders'), wikiLink('module-temp.html#placeholders-in-paths', t('moreWiki'))])
    ]));
    return wrap;
  }

  function setValSilent(sec, name, value) { secObj(sec, true)[name] = value; }
  function clearBadPrefix(p) { for (const k of Array.from(bad)) if (k.startsWith(p)) bad.delete(k); }

  function render() { renderNav(); renderContent(); updateToolbar(); }

  // ---------------------------------------------------------- Workflows --
  async function load() {
    $('status').textContent = t('loading');
    const r = await api('GET', 'state');
    if (r.status !== 200) {
      banner = { kind: 'err', nodes: [r.data.error || t('errorStatus', r.status)] };
      renderMessages();
      $('status').textContent = t('statusError');
      return;
    }
    S = r.data;
    S.schema = asList(S.schema);
    applyStaticTexts();
    try { cfg = JSON.parse(S.configText || '{}'); } catch (e) { cfg = null; S.error = S.error || t('unreadable'); }
    if (cfg !== null && !isObj(cfg)) cfg = {};
    bad.clear(); errors = []; warnings = []; banner = null;
    if (cfg) baseline = currentText();
    if (S.error && S.configText) banner = { kind: 'warn', nodes: [S.error] };
    else if (S.hasComments) {
      banner = { kind: 'warn', nodes: [t('comments1'), el('code', { text: 'backup\\' }), t('comments2'), wikiLink('configuration.html', t('wiki')), t('comments3')] };
    }
    $('footer').textContent = t('file', S.configPath);
    render();
  }

  async function save() {
    if (!cfg) return;
    if (bad.size) { banner = { kind: 'err', nodes: [t('fixFirst')] }; renderMessages(); return; }
    const text = currentText();
    $('btnSave').disabled = true;
    $('status').textContent = t('saving');
    const r = await api('POST', 'save', { stamp: S.stamp, configText: text });
    banner = null;
    if (r.status === 200) {
      if (r.data.lang && r.data.lang !== S.lang) { await load(); return; }   // language changed: reload texts and schema
      S.stamp = r.data.stamp; S.hasComments = false; baseline = text;
      errors = []; warnings = asList(r.data.warnings);
      const time = new Date().toLocaleTimeString(lang() === 'de' ? 'de-DE' : 'en-GB', { hour: '2-digit', minute: '2-digit' });
      banner = { kind: 'ok', nodes: [t('savedAt', time) + (r.data.backup ? t('backupOf') : ''), r.data.backup ? el('code', { text: r.data.backup }) : null] };
    } else if (r.status === 409) {
      banner = { kind: 'err', nodes: [r.data.message + ' ', el('button', { class: 'btn small', type: 'button', text: t('reloadButton'), onclick: () => load() })] };
    } else if (r.status === 422) {
      errors = asList(r.data.errors); warnings = asList(r.data.warnings);
    } else {
      banner = { kind: 'err', nodes: [r.data.error || t('errorStatus', r.status)] };
    }
    render();
  }

  async function reload() {
    if (isDirty() && !confirm(t('confirmReload'))) return;
    await load();
  }

  async function done() {
    if (isDirty() && !confirm(t('confirmDone'))) return;
    finished = true;
    await api('POST', 'exit');
    document.querySelector('.layout').replaceChildren(el('div', { class: 'done' }, [
      el('h1', { text: t('endedTitle') }),
      el('p', { text: t('endedText') })
    ]));
  }

  // -------------------------------------------------------------- Start --
  $('btnSave').addEventListener('click', save);
  $('btnReload').addEventListener('click', reload);
  $('btnDone').addEventListener('click', done);
  document.addEventListener('keydown', ev => { if ((ev.ctrlKey || ev.metaKey) && ev.key.toLowerCase() === 's') { ev.preventDefault(); save(); } });
  window.addEventListener('beforeunload', ev => { if (!finished && isDirty()) { ev.preventDefault(); ev.returnValue = ''; } });
  window.addEventListener('pagehide', () => { if (!finished) navigator.sendBeacon('/api/closing?t=' + encodeURIComponent(token)); });
  setInterval(() => { if (!finished) api('POST', 'ping'); }, 20000);
  load();
})();
