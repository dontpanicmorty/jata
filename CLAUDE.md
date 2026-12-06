# Jata – rules for this app

## Build and platform
- Build with `./build_app.sh`, which writes `build/Jata.app`. Run the tests with `swift test`.
- The app is sandboxed with no network access (`entitlements.plist`). Keep it that way: it must work fully offline.
- No Homebrew. Install tools from the vendor's own download or installer.

## Rules for changes
- Keep each commit about this app only.
- Never put personal information in this app: no names, usernames, email addresses, home-folder paths, machine names or personal file and folder names. That covers code, scripts, docs, tests, sample data, comments and build settings such as bundle identifiers. Building or running the app must never require personal information.
- No Claude Code watermarks or attribution: no `Co-Authored-By: Claude` trailers or "Generated with Claude Code" lines in commits, pull requests, releases or files.
- Keep plans for deferred or prospective work out of this folder.
