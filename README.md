<p align="center">
  <img src="assets/vibeybar-banner.gif" alt="VibeyBar switching between Touch Bar presets" width="100%">
</p>

VibeyBar turns the Touch Bar on a MacBook Pro into a small dashboard for coding with AI assistants. Vibey, a little robot, sits on a card for Claude and another for ChatGPT and Codex, and acts out what each one is doing.

I built it because I kept switching to a terminal to see whether an agent had stopped to ask something. Now I glance down.

> **Early release.** I have only run it on a 13-inch M1 MacBook Pro with macOS 27.3. If it breaks on yours, please open an issue.

## Moods

**Working**

<img src="docs/media/mood-working.png" alt="Working" width="100%">

**Replying**

<img src="docs/media/mood-replying.png" alt="Replying" width="100%">

**Needs you**

<img src="docs/media/mood-needs-you.png" alt="Needs you" width="100%">

**Done**

<img src="docs/media/mood-done.png" alt="Done" width="100%">

**Dozing, after 2 quiet minutes**

<img src="docs/media/mood-dozing.png" alt="Dozing, after 2 quiet minutes" width="100%">

**Asleep, after 5**

<img src="docs/media/mood-asleep.png" alt="Asleep, after 5" width="100%">

## Make it yours

Open VibeyBar, drag blocks onto the bar and press Apply. Blocks can go anywhere there is room. You can rename a card, recolour it and choose what holding it does.

<img src="docs/media/07-editor.jpg" alt="The VibeyBar editor" width="100%">

**Focus**

<img src="docs/media/preset-focus.png" alt="Focus preset" width="100%">

**Music**

<img src="docs/media/preset-music.png" alt="Music preset" width="100%">

**Web day**

<img src="docs/media/preset-webday.png" alt="Web day preset" width="100%">

**Minimal**

<img src="docs/media/preset-minimal.png" alt="Minimal preset" width="100%">

Tap a card to jump to that assistant. Hold it, or tap its logo, to open a menu with usage, the current task and shortcuts. If an agent is waiting for an answer, the card turns yellow. VibeyBar never approves anything for you.

To add your own projects, open Projects on the bar and tap Add.

## Requirements

- A MacBook Pro with a Touch Bar, on macOS 13 or later
- Claude Code, Codex, or the Claude or ChatGPT desktop app
- Apple's command line tools (`xcode-select --install`) to show Claude usage, or to build from source

## Install

1. Download `VibeyBar.dmg` from the latest release.
2. Drag VibeyBar into Applications and open it.
3. macOS will warn you because the app is not notarized. Go to System Settings, Privacy & Security, and press Open Anyway.
4. Follow the installer. When it asks for Accessibility, turn on Vibey Touch Bar.

<img src="docs/media/04-installs.jpg" alt="The installer lists everything it adds" width="100%">

### Or with Homebrew

```sh
brew tap Matteotoberl/vibeybar https://github.com/Matteotoberl/vibeybar
brew trust --cask Matteotoberl/vibeybar/vibeybar
brew install --cask Matteotoberl/vibeybar/vibeybar
```

Open VibeyBar afterwards. The macOS warning in step 3 still applies.

## Build it yourself

```sh
git clone https://github.com/Matteotoberl/vibeybar && cd vibeybar && ./build.sh
```

The disk image lands on your Desktop. `./build.sh --update` also installs it over the copy in Applications.

## Uninstall

```sh
launchctl bootout gui/$(id -u)/com.devbar.pro
rm -f ~/Library/LaunchAgents/com.devbar.pro.plist
tccutil reset Accessibility com.devbar.pro
```

Then delete VibeyBar from Applications and the `~/.devbar` folder. If you turned on agent hooks or Claude usage, restore your settings from `~/.claude/settings.json.vibeybar-bak` and `~/.codex/hooks.json.vibeybar-bak`, or remove the lines that mention `.agent-notify` and `.devbar`, before deleting `~/.agent-notify`.

## How it works

VibeyBar reads what the assistants already write on your Mac. It follows Codex session logs in `~/.codex/sessions` and asks `codex app-server` for your rate limits. For Claude Code it uses hooks and a status line script, so the Claude usage figure appears only after Claude Code has replied in a terminal. For the desktop apps it uses Accessibility to look for the Stop button.

It never stores or logs tokens, and it sends nothing of its own anywhere. Web app buttons load their pages in Safari.

The system-wide Touch Bar is only reachable through private macOS APIs. A macOS update can break it, and it cannot go in the App Store.

## Credits and licence

MIT, see [LICENSE](LICENSE). Third-party files are listed in [THIRD-PARTY.txt](THIRD-PARTY.txt). VibeyBar is not affiliated with Anthropic or OpenAI. Claude is a trademark of Anthropic, and Codex and ChatGPT are trademarks of OpenAI.
