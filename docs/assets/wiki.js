// CrapCleaner wiki – copy buttons and command generator.
// Texts come from window.CC_TEXT (written by docs\build.ps1 from lang\*.psd1, keys "wiki.*").
(function () {
  var T = window.CC_TEXT || {};
  function t(key) {
    var args = Array.prototype.slice.call(arguments, 1);
    var s = T[key] !== undefined ? T[key] : key;
    return s.replace(/\{(\d+)\}/g, function (m, i) { return args[i] !== undefined ? String(args[i]) : m; });
  }

  document.querySelectorAll('.codeblock').forEach(function (block) {
    var btn = document.createElement('button');
    btn.className = 'copy'; btn.type = 'button'; btn.textContent = t('copy');
    btn.addEventListener('click', function () {
      navigator.clipboard.writeText(block.querySelector('code').innerText).then(function () {
        btn.textContent = t('copied');
        setTimeout(function () { btn.textContent = t('copy'); }, 1500);
      });
    });
    block.appendChild(btn);
  });

  var builder = document.getElementById('builder');
  var modules = window.CC_MODULES;
  if (!builder || !modules) return;

  modules.forEach(function (m) {
    var label = document.createElement('label');
    var cb = document.createElement('input');
    cb.type = 'checkbox'; cb.value = m.id; cb.checked = m.def;
    label.appendChild(cb);
    var a = document.createElement('a');
    a.href = 'module-' + m.id + '.html'; a.textContent = m.name;
    label.appendChild(a);
    if (m.admin) label.appendChild(document.createTextNode(t('admin')));
    builder.appendChild(label);
  });

  function el(id) { return document.getElementById(id); }

  function update() {
    var picked = Array.prototype.filter.call(builder.querySelectorAll('input'), function (c) { return c.checked; })
      .map(function (c) { return c.value; });
    var analyze = el('optAnalyze').checked, yes = el('optYes'), noElev = el('optNoElevate').checked, bat = el('optBat').checked;
    yes.disabled = analyze;

    var cmd = bat ? 'Start-CrapCleaner.bat' : '.\\CrapCleaner.ps1';
    if (picked.length === modules.length) cmd += ' -Modules all';
    else if (picked.length) cmd += ' -Modules ' + picked.join(',');
    if (analyze) cmd += ' -Analyze';
    else if (yes.checked) cmd += ' -Yes';
    if (noElev) cmd += ' -NoElevate';
    el('cmdOut').textContent = cmd;

    var warn = [];
    if (!picked.length) warn.push(t('warnNoModules'));
    if (noElev) {
      var skipped = modules.filter(function (m) { return m.admin && picked.indexOf(m.id) >= 0; }).map(function (m) { return m.name; });
      if (skipped.length) warn.push(t('warnSkipped', skipped.join(', ')));
    }
    if (!analyze && yes.checked && picked.indexOf('recyclebin') >= 0) warn.push(t('warnRecycle'));
    el('cmdWarn').hidden = !warn.length;
    el('cmdWarn').textContent = warn.join(' ');
  }

  document.querySelectorAll('[data-set]').forEach(function (b) {
    b.addEventListener('click', function () {
      var mode = b.getAttribute('data-set');
      builder.querySelectorAll('input').forEach(function (c, i) {
        c.checked = mode === 'all' ? true : mode === 'none' ? false : modules[i].def;
      });
      update();
    });
  });
  document.querySelectorAll('#generator input').forEach(function (i) { i.addEventListener('change', update); });
  update();
})();
