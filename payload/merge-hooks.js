ObjC.import('Foundation');
const home = $.NSHomeDirectory().js, H = home + '/.agent-notify/hook ';
function load(path) {
  const fm = $.NSFileManager.defaultManager; let cfg = {};
  if (fm.fileExistsAtPath(path)) {
    const s = $.NSString.stringWithContentsOfFileEncodingError(path, $.NSUTF8StringEncoding, null).js;
    cfg = s.trim() ? JSON.parse(s) : {};
  }
  cfg.hooks = cfg.hooks || {};
  for (const ev of Object.keys(cfg.hooks)) {
    cfg.hooks[ev] = cfg.hooks[ev].map(g => ({ ...g, hooks: (g.hooks || []).filter(h => !/\/\.(mtmr|agent-notify)\//.test(h.command || '')) })).filter(g => g.hooks.length);   // only our own lines, never yours
    if (!cfg.hooks[ev].length) delete cfg.hooks[ev];
  }
  return cfg;
}
function add(cfg, agent, ev, matcher) {
  const arr = cfg.hooks[ev] = cfg.hooks[ev] || [];
  const g = { hooks: [{ type: 'command', command: H + agent + ' ' + ev }] };
  if (matcher !== undefined) g.matcher = matcher;
  arr.push(g);
}
function save(path, cfg) {
  $.NSString.alloc.initWithUTF8String(JSON.stringify(cfg, null, 2))
    .writeToFileAtomicallyEncodingError(path, true, $.NSUTF8StringEncoding, null);
}
let c = load(home + '/.claude/settings.json');
add(c, 'claude', 'UserPromptSubmit'); add(c, 'claude', 'PreToolUse', '*'); add(c, 'claude', 'PermissionRequest'); add(c, 'claude', 'PostToolUse', '*'); add(c, 'claude', 'Stop');
let x = load(home + '/.codex/hooks.json');
add(x, 'codex', 'UserPromptSubmit'); add(x, 'codex', 'PreToolUse'); add(x, 'codex', 'PermissionRequest'); add(x, 'codex', 'PostToolUse'); add(x, 'codex', 'Stop');
save(home + '/.claude/settings.json', c);
save(home + '/.codex/hooks.json', x);
'merged'
