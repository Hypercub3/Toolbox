'use strict';
const vscode = require('vscode');
const config = () => vscode.workspace.getConfiguration('focusSplit');
const valid = n => Number.isInteger(n) && n >= 50 && n <= 95;

function activate(context) {
  const tabs = vscode.window.tabGroups;
  const run = (...args) => vscode.commands.executeCommand(...args);
  let previous, timer, revision = 0;
  const column = () => tabs.all.length === 2 ? tabs.activeTabGroup.viewColumn : 0;

  async function resize(ticket) {
    const active = column();
    if (![1, 2].includes(active) || !config().get('enabled', true)) return;
    const layout = await run('vscode.getEditorLayout');
    if (ticket !== revision || column() !== active) return;
    if (layout?.orientation !== 0 || layout.groups?.length !== 2 ||
        layout.groups.some(group => group.groups?.length)) return;
    const width = config().get('activeWidth', 75);
    if (!valid(width)) return;
    const left = (active === 1 ? width : 100 - width) / 100;
    const [a, b] = layout.groups.map(g => g.size);
    if (Math.abs(a / (a + b) - left) < 0.002) return;
    await run('vscode.setEditorLayout', {
      orientation: 0, groups: [{size: left}, {size: 1 - left}]
    });
  }

  function schedule(force = false) {
    const active = column();
    if (!force && previous === active) return;
    previous = active;
    const ticket = ++revision;
    clearTimeout(timer);
    // Wait for focus to settle, including when a preview opens in a new group.
    if (active) timer = setTimeout(() => {
      resize(ticket).catch(err => console.warn('Focus Split:', err.message));
    }, 100);
  }

  context.subscriptions.push(
    tabs.onDidChangeTabGroups(() => schedule()),
    vscode.window.onDidChangeActiveTextEditor(() => schedule()),
    vscode.workspace.onDidChangeConfiguration(event => {
      if (event.affectsConfiguration('focusSplit')) schedule(true);
    }),
    vscode.commands.registerCommand('focusSplit.setWidth', async () => {
      const input = await vscode.window.showInputBox({
        title: 'Focus Split',
        prompt: 'Active column width in percent (50-95). Enter 75 for a 75/25 split.',
        value: String(config().get('activeWidth', 75)),
        validateInput: s => valid(Number(s)) ? undefined : 'Enter a whole number from 50 to 95.'
      });
      if (input === undefined) return;
      await config().update('activeWidth', Number(input), vscode.ConfigurationTarget.Global);
      schedule(true);
    }),
    vscode.commands.registerCommand('focusSplit.toggle', async () => {
      const enabled = !config().get('enabled', true);
      await config().update('enabled', enabled, vscode.ConfigurationTarget.Global);
      vscode.window.setStatusBarMessage('Focus Split ' + (enabled ? 'on' : 'off'), 2500);
    }),
    { dispose() { ++revision; clearTimeout(timer); } }
  );
  schedule(true);
}
module.exports = { activate };

