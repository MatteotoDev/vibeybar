# Contributing

Thanks for looking. VibeyBar is small on purpose, so the bar for changes is simple: keep it fast and readable, and keep it away from anything it does not need to touch.

## Reporting a bug

Open an issue and include:

- Your Mac model and macOS version
- What you did and what you expected
- The last lines of `~/.devbar/devbar.log`

Read the logs before you paste them and remove anything private, such as project names or paths you would rather not share. VibeyBar never writes tokens to its logs, so a token in a log means something else put it there.

## Sending a change

1. Open an issue first for anything bigger than a small fix.
2. Keep the diff small and explain why in the pull request.
3. Do not add dependencies. The app is plain Swift and AppKit and builds with `swiftc`.
4. Never add code that approves a permission prompt for the user.
5. Do not read or store credentials.

## Style

Prefer native APIs and short functions. If a line needs a comment to be understood, rewrite the line first.
