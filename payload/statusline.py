import json,os,shutil
p=os.path.expanduser('~/.claude/settings.json'); cmd=os.path.expanduser('~/.devbar/claude-status.sh')
s=json.load(open(p)) if os.path.exists(p) else {}
sc=s.get('statusLine') or {}
if cmd not in (sc.get('command') or ''):
    if os.path.exists(p) and not os.path.exists(p+'.devbar-bak'): shutil.copy(p,p+'.devbar-bak')
    if sc.get('command'): open(os.path.expanduser('~/.devbar/status.prev'),'w').write(sc['command'])
    s['statusLine']={'type':'command','command':cmd}
    os.makedirs(os.path.dirname(p),exist_ok=True); json.dump(s,open(p,'w'),indent=2)
    print('Claude usage hooked into the Claude Code statusline')
