#!/bin/bash
# VibeyBar setup. Run by the VibeyBar app when you press Install. No sudo, nothing is deleted from your own projects.
R="$(cd "$(dirname "$0")" && pwd)"; DB="$HOME/.devbar"; AN="$HOME/.agent-notify"; LA="$HOME/Library/LaunchAgents"; ME="gui/$(id -u)"
p() { echo "@$1"; }                                   # progress for the window
die() { echo "!$1"; exit 1; }
umask 077; mkdir -p "$DB/sprites" "$AN" "$LA" || die "Could not create the .devbar folder in your home folder."
p 5
for a in claude codex; do mkdir -p "$DB/sprites/$a"; cp -f "$R/sprites/$a/"*.png "$DB/sprites/$a/" || die "Could not copy Vibey's pictures."; done
touch "$DB/projects.txt" "$DB/folders.txt"
[ -s "$DB/folders.txt" ] || printf '%s\n' 'Home|~' 'Desktop|~/Desktop' 'Downloads|~/Downloads' 'Documents|~/Documents' 'Pictures|~/Pictures' > "$DB/folders.txt"
cp -f "$R/devbar" "$DB/devbar.new" && chmod +x "$DB/devbar.new" && mv -f "$DB/devbar.new" "$DB/devbar" || die "Could not copy the control script."
p 30
launchctl bootout "$ME/com.devbar.pro" >/dev/null 2>&1; pkill -x devbar-app 2>/dev/null; sleep 0.6
# Same program as before = leave it alone, so macOS keeps the Accessibility permission you already gave.
N="Vibey Touch Bar.app"; H="$DB/$N"; X="Contents/MacOS/devbar-app"
if ! cmp -s "$R/$N/$X" "$H/$X"; then
  rm -rf "$H.new"; cp -R "$R/$N" "$H.new" && rm -rf "$H" && mv "$H.new" "$H" || die "Could not copy the Touch Bar app."
  # macOS ties the permission to the exact program, so an old "on" switch would do nothing for the new one. Clear only Vibey's own entry and ask again.
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$H" >/dev/null 2>&1
  tccutil reset Accessibility com.devbar.pro >/dev/null 2>&1
fi
[ -L "$DB/devbar-app" ] || rm -f "$DB/devbar-app"; ln -sfn "$H/$X" "$DB/devbar-app"; rm -f "$DB/ax" "$DB/ax.ask"
p 55
if [ "$LOGIN" = 1 ]; then PL="$LA/com.devbar.pro.plist"; else PL="$DB/com.devbar.pro.plist"; rm -f "$LA/com.devbar.pro.plist"; fi
cat > "$PL" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>com.devbar.pro</string>
<key>ProgramArguments</key><array><string>$H/$X</string></array>
<key>RunAtLoad</key><true/>
<key>ProcessType</key><string>Interactive</string>
<key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
<key>StandardErrorPath</key><string>$DB/devbar.log</string>
</dict></plist>
PLIST
p 70
if [ "$HOOKS" = 1 ]; then   # safe to run again: our own entries are replaced, yours are left alone
  cp -f "$R/agent-hook" "$AN/hook"; cp -f "$R/merge-hooks.js" "$AN/merge-hooks.js"; chmod +x "$AN/hook"; mkdir -p "$HOME/.claude" "$HOME/.codex"
  for f in "$HOME/.claude/settings.json" "$HOME/.codex/hooks.json"; do [ -f "$f" ] && [ ! -f "$f.vibeybar-bak" ] && cp "$f" "$f.vibeybar-bak"; done
  osascript -l JavaScript "$AN/merge-hooks.js" >/dev/null 2>&1 || echo "?The agent hooks could not be added. Check your Claude and Codex settings."
fi
if [ "$STATUS" = 1 ]; then
  if xcode-select -p >/dev/null 2>&1; then
    cp -f "$R/claude-status.sh" "$DB/claude-status.sh"; chmod +x "$DB/claude-status.sh"
    /usr/bin/python3 "$R/statusline.py" >/dev/null 2>&1 || echo "?Claude usage could not be added to Claude Code."
  else echo "?Claude usage needs Apple's command line tools, so it was skipped."; fi
fi
p 85
pkill -x MTMR 2>/dev/null
launchctl bootstrap "$ME" "$PL" 2>/dev/null || launchctl load "$PL" 2>/dev/null
for i in 1 2 3 4 5 6 7 8; do sleep 0.5; pgrep -x devbar-app >/dev/null && break; done
sleep 1
pgrep -x devbar-app >/dev/null || die "The Touch Bar app stopped straight away. Details are in .devbar/devbar.log in your home folder."
p 100
