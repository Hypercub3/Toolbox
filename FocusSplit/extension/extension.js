'use strict';

const vscode = require('vscode');
const { window, workspace, commands } = vscode;
const settings = () => workspace.getConfiguration('focusSplit');
const save = (key, value) => settings().update(key, value, vscode.ConfigurationTarget.Global);
const valid = (n, min, max) => Number.isInteger(n) && n >= min && n <= max;

function preferences() {
  const cfg = settings();
  const size = cfg.get('activeWidth', 75); // Keep the 1.0 setting for both axes.
  const delay = cfg.get('resizeDelay', 100);
  return {
    size: valid(size, 50, 95) ? size : 75,
    delay: valid(delay, 0, 2000) ? delay : 100,
    enabled: cfg.get('enabled', true),
    restore: cfg.get('restoreOnDisable', true)
  };
}

// Layout sizes can be pixels or fractions. Never flatten a nested layout.
function readSplit(layout) {
  if (![0, 1].includes(layout?.orientation) || layout.groups?.length !== 2) return;
  if (!layout.groups.every(g => !g.groups?.length && Number.isFinite(g.size) && g.size > 0)) return;
  const [a, b] = layout.groups.map(g => g.size);
  return { orientation: layout.orientation, first: a / (a + b) };
}

async function askNumber(title, prompt, key, current, min, max) {
  const check = s => /^\d+$/.test(s.trim()) && valid(Number(s), min, max)
    ? undefined : 'Enter a whole number from ' + min + ' to ' + max + '.';
  const input = await window.showInputBox({
    title: 'Focus Split: ' + title, prompt, value: String(current), validateInput: check
  });
  if (input !== undefined && !check(input)) await save(key, Number(input));
}

let shutdown;
function activate(context) {
  const groups = window.tabGroups;
  const bar = window.createStatusBarItem('focusSplit.controls', vscode.StatusBarAlignment.Right, 10);
  bar.name = 'Focus Split';
  bar.command = 'focusSplit.menu';
  let prefs = preferences();
  let original, timer, previous, disposed = false;
  let generation = 0, pair = 0, queue = Promise.resolve();

  function active() {
    if (groups.all.length !== 2) return 0;
    const n = groups.activeTabGroup?.viewColumn;
    return n === 1 || n === 2 ? n : 0;
  }

  function display() {
    bar.text = '$(split-horizontal) Focus Split: ' + (prefs.enabled ? prefs.size + '%' : 'Off');
    bar.tooltip = (prefs.enabled ? 'Auto resize on' : 'Auto resize off') +
      ' · ' + prefs.size + '% · ' + prefs.delay + ' ms\nClick for Focus Split controls';
    bar.show();
  }

  function cancel() {
    clearTimeout(timer);
    generation++;
  }

  // Serialize commands so a late resize cannot overwrite a newer restore.
  function apply(mode) {
    const ticket = generation, currentPair = pair, position = active();
    const stale = () => currentPair !== pair || !active() ||
      (mode !== 'restore' && (disposed || ticket !== generation || position !== active()));
    queue = queue.then(async () => {
      if (stale() || (mode === 'restore' && !original)) return;
      const split = readSplit(await commands.executeCommand('vscode.getEditorLayout'));
      if (stale()) return;
      if (!split || original?.orientation !== split.orientation) original = undefined;
      if (!split) return;

      let first;
      if (mode === 'restore') {
        if (!original) return;
        first = original.first;
        original = undefined;
      } else {
        if (prefs.enabled && !original) original = split;
        const percent = mode === 'equalize' ? 50 : prefs.size;
        first = (position === 1 ? percent : 100 - percent) / 100;
      }
      if (Math.abs(first - split.first) < 0.002) return;
      await commands.executeCommand('vscode.setEditorLayout', {
        orientation: split.orientation, groups: [{ size: first }, { size: 1 - first }]
      });
    }).catch(error => console.warn('Focus Split:', error.message));
    return queue;
  }

  function schedule(force = false) {
    if (disposed || !prefs.enabled) return;
    const position = active();
    if (!force && previous === position) return;
    previous = position;
    cancel();
    if (position) timer = setTimeout(() => apply('resize'), prefs.delay);
  }

  function stop() {
    cancel();
    previous = undefined;
    if (prefs.restore && original) return apply('restore');
    original = undefined;
    return queue;
  }

  function changed() {
    const wasEnabled = prefs.enabled;
    prefs = preferences();
    display();
    if (prefs.enabled) schedule(true);
    else if (wasEnabled) stop();
  }

  async function menu() {
    const item = await window.showQuickPick([
      { label: prefs.enabled ? 'Turn Off Auto Resize' : 'Turn On Auto Resize', id: 'toggle',
        description: prefs.enabled ? (prefs.restore ? 'Restore the original split' : 'Keep this split') : '' },
      { label: 'Set Active Size', description: prefs.size + '%', id: 'setWidth' },
      { label: 'Set Resize Delay', description: prefs.delay + ' ms', id: 'setDelay' },
      ...(active() ? [{ label: 'Equalize Once', description: '50/50', id: 'equalize' }] : [])
    ], { title: 'Focus Split' });
    if (item) return commands.executeCommand('focusSplit.' + item.id);
  }

  const register = (name, fn) => commands.registerCommand('focusSplit.' + name, fn);
  context.subscriptions.push(
    bar,
    // Follow the active group even when neither editor is a text editor.
    groups.onDidChangeTabGroups(event => {
      const replaced = event.opened.length > 0 || event.closed.length > 0;
      if (replaced) {
        pair++;
        original = undefined;
        cancel();
      }
      schedule(replaced);
    }),
    groups.onDidChangeTabs(() => schedule()),
    window.onDidChangeActiveTextEditor(() => schedule()),
    window.onDidChangeActiveNotebookEditor(() => schedule()),
    window.onDidChangeWindowState(state => { if (state.focused) schedule(); }),
    workspace.onDidChangeConfiguration(event => {
      if (event.affectsConfiguration('focusSplit')) changed();
    }),
    register('menu', menu),
    register('toggle', () => save('enabled', !prefs.enabled)),
    register('setWidth', () => askNumber('Set Active Size',
      'Percentage of width or height for the focused editor', 'activeWidth', prefs.size, 50, 95)),
    register('setDelay', () => askNumber('Set Resize Delay',
      'Milliseconds to wait after switching groups', 'resizeDelay', prefs.delay, 0, 2000)),
    register('equalize', () => {
      if (!active()) return window.setStatusBarMessage('Focus Split needs two editor groups', 2500);
      cancel();
      return apply('equalize');
    }),
    { dispose() { disposed = true; cancel(); } }
  );
  shutdown = () => {
    disposed = true;
    return prefs.enabled ? stop() : queue;
  };
  display();
  schedule(true);
}

function deactivate() {
  return shutdown?.();
}

module.exports = { activate, deactivate };
