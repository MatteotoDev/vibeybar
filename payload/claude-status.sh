#!/bin/bash
in=$(cat)
printf '%s' "$in" | /usr/bin/python3 -c '
import sys,json,os
try:
    d=json.load(sys.stdin).get("rate_limits") or {}
    f=d.get("five_hour"); w=d.get("seven_day")
    def g(x):
        if not x or x.get("used_percentage") is None: return "-|-"
        return str(round(x["used_percentage"]))+"|"+str(int(x.get("resets_at") or 0))
    if f or w: open(os.path.expanduser("~/.devbar/usage.claude"),"w").write(g(f)+"|"+g(w))
except Exception: pass
' 2>/dev/null
prev=$(cat "$HOME/.devbar/status.prev" 2>/dev/null)
if [ -n "$prev" ]; then printf '%s' "$in" | eval "$prev"; else echo "Claude Code"; fi
