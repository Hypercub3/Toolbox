'use strict';
// Run with Node.js from this folder: node test.js
const assert = require('node:assert/strict');
const fs = require('node:fs');
const source = fs.readFileSync(__dirname + '/extension/extension.js', 'utf8');
const manifest = require('./extension/package.json');

function mock(options = {}) {
  const listeners = {}, handlers = {}, timers = new Map(), writes = [];
  const on = name => fn => {
    listeners[name] = fn;
    return { dispose() { delete listeners[name]; } };
  };
  const bar = { show() {}, dispose() {} };
  const groups = {
    all: [{ viewColumn: 1 }, { viewColumn: 2 }],
    onDidChangeTabs: on('tabs'), onDidChangeTabGroups: on('groups')
  };
  groups.activeTabGroup = groups.all[0];
  const api = {
    ConfigurationTarget: { Global: 1 }, StatusBarAlignment: { Right: 1 },
    window: {
      tabGroups: groups, createStatusBarItem: () => bar,
      onDidChangeActiveTextEditor: on('text'), onDidChangeActiveNotebookEditor: on('notebook'),
      onDidChangeWindowState: on('window'), setStatusBarMessage() {},
      showQuickPick: items => items.find(item => item.id === m.choice),
      showInputBox: box => box.validateInput(m.input) ? undefined : m.input
    },
    workspace: {
      onDidChangeConfiguration: on('settings'),
      getConfiguration: () => ({
        get: (key, fallback) => options[key] ?? fallback,
        update(key, value) {
          options[key] = value;
          listeners.settings({ affectsConfiguration: () => true });
        }
      })
    },
    commands: {
      registerCommand(id, fn) { handlers[id] = fn; return { dispose() {} }; },
      executeCommand(id, arg) {
        if (id === 'vscode.getEditorLayout') return m.pending || m.layout;
        if (id === 'vscode.setEditorLayout') { writes.push(arg); m.layout = arg; return; }
        return handlers[id]();
      }
    }
  };
  const mod = { exports: {} };
  const set = (fn, ms) => { timers.set(fn, ms); return fn; };
  const load = new Function('module', 'require', 'setTimeout', 'clearTimeout', source);
  load(mod, name => { assert.equal(name, 'vscode'); return api; }, set, fn => timers.delete(fn));
  const m = {
    options, handlers, bar, writes, groups, timers, listeners,
    layout: { orientation: 0, groups: [{ size: 600 }, { size: 400 }] },
    focus(n, event = 'groups') {
      groups.activeTabGroup = groups.all[n - 1];
      listeners[event]({ opened: [], closed: [] });
    },
    async flush() {
      for (const fn of [...timers.keys()]) { timers.delete(fn); await fn(); }
      await Promise.resolve();
      await Promise.resolve();
    },
    run: name => handlers['focusSplit.' + name](),
    stop: () => mod.exports.deactivate(),
    first() { return m.layout.groups[0].size; }
  };
  mod.exports.activate({ subscriptions: [] });
  return m;
}

async function test() {
  const a = mock();
  for (const c of [...manifest.contributes.commands, ...manifest.contributes.keybindings])
    assert.equal(typeof a.handlers[c.command], 'function');
  assert.equal(a.bar.command, 'focusSplit.menu');
  assert.equal([...a.timers.values()][0], 100);
  await a.flush();
  assert.equal(a.first(), 0.75);
  a.focus(2);
  a.focus(1);
  a.focus(2, 'tabs'); // Custom editor, no active text editor event.
  assert.equal(a.timers.size, 1);
  await a.flush();
  assert.equal(a.first(), 0.25);
  assert.equal(a.writes.length, 2);
  a.focus(2);
  assert.equal(a.timers.size, 0);
  a.input = '81';
  a.choice = 'setWidth';
  await a.run('menu');
  await a.flush();
  assert.equal(a.first(), 0.19);
  assert.ok(a.bar.text.includes('81%'));
  await a.run('equalize');
  assert.equal(a.first(), 0.5);
  assert.equal(a.options.activeWidth, 81);
  a.focus(1, 'notebook');
  await a.flush();
  assert.equal(a.first(), 0.81);
  await a.run('toggle');
  await a.stop();
  assert.equal(a.first(), 0.6);
  assert.ok(a.bar.text.includes('Off'));

  const b = mock({ enabled: false, activeWidth: 70, resizeDelay: 0 });
  b.layout.orientation = 1;
  await b.flush();
  assert.equal(b.writes.length, 0);
  await b.run('toggle');
  assert.equal([...b.timers.values()][0], 0);
  await b.flush();
  assert.equal(b.first(), 0.7);
  b.focus(2);
  await b.flush();
  assert.equal(b.first(), 0.3);
  assert.equal(b.layout.orientation, 1);
  b.input = '2000';
  await b.run('setDelay');
  assert.equal([...b.timers.values()][0], 2000);
  b.input = '2001';
  await b.run('setDelay');
  assert.equal(b.options.resizeDelay, 2000);
  for (const s of ['49', '96', '75.5', '', '0x40']) {
    b.input = s;
    await b.run('setWidth');
    assert.equal(b.options.activeWidth, 70);
  }
  await b.stop();
  assert.equal(b.timers.size, 0);
  assert.equal(b.first(), 0.6);

  const c = mock({ restoreOnDisable: false });
  await c.flush();
  c.focus(2);
  await c.run('toggle');
  await c.flush();
  assert.equal(c.first(), 0.75);
  assert.equal(c.timers.size, 0);

  const d = mock();
  await d.flush();
  d.groups.all.push({ viewColumn: 3 });
  d.listeners.groups({ opened: [d.groups.all[2]], closed: [] });
  await d.flush();
  assert.equal(d.writes.length, 1);
  d.layout.groups = [{ size: 35 }, { size: 65 }];
  d.listeners.groups({ opened: [], closed: [d.groups.all.pop()] });
  await d.flush();
  await d.stop();
  assert.equal(d.first(), 0.35);

  const e = mock();
  e.layout.groups[0].groups = [{}, {}];
  await e.flush();
  assert.equal(e.writes.length, 0);
  const f = mock();
  await f.flush();
  f.layout.orientation = 1;
  await f.stop();
  assert.equal(f.writes.length, 1);

  const g = mock();
  let resolve;
  g.pending = new Promise(done => { resolve = done; });
  const waiting = g.flush();
  await Promise.resolve();
  g.focus(2);
  resolve(g.layout);
  await waiting;
  assert.equal(g.writes.length, 0);
  await g.flush();
  assert.equal(g.first(), 0.25);

  const h = mock({ activeWidth: 95 });
  await h.flush();
  assert.equal(h.first(), 0.95);
  h.input = '50';
  await h.run('setWidth');
  await h.flush();
  assert.equal(h.first(), 0.5);
  h.focus(2);
  await h.flush();
  assert.equal(h.writes.length, 2);
  h.groups.all.pop();
  h.listeners.groups({ opened: [], closed: [{}] });
  await h.stop();
  assert.equal(h.writes.length, 2);

  const i = mock();
  await i.flush();
  i.focus(2);
  let finish;
  i.pending = new Promise(done => { finish = done; });
  const pending = i.flush();
  await Promise.resolve();
  await i.run('toggle');
  finish(i.layout);
  await pending;
  await i.stop();
  assert.equal(i.first(), 0.6);
  assert.equal(i.writes.length, 2);

  const j = mock({ activeWidth: 300, resizeDelay: -1 });
  assert.equal([...j.timers.values()][0], 100);
  await j.flush();
  assert.equal(j.first(), 0.75);
  j.layout.groups = [{ size: 0.4 }, { size: 0.6 }];
  j.focus(1, 'text');
  await j.flush();
  assert.equal(j.first(), 0.4);
  j.focus(2);
  await j.flush();
  assert.equal(j.first(), 0.25);
}
test().then(() => console.log('Focus Split tests passed'));
