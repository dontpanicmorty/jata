# Jaṭā – rules for this app

## Build and platform
- Build with `./build_app.sh`, which writes `build/Jaṭā.app`. Run the tests with `swift test`.
- The app is sandboxed with no network access (`entitlements.plist`). Keep it that way: it must work fully offline.
- No Homebrew. Install tools from the vendor's own download or installer.

## Where this app is developed
This app is developed inside a larger private repository, under `apps_and_builds/jata/`. An automated sync publishes the folder, and only that folder, to its own public repository. Make changes in the private repository, not in a clone of the public one: the next sync replaces the public history.
- Keep commits that touch this folder about this app only. Their messages are copied to the public repository.
- Never put personal information in this app: no names, usernames, email addresses, home-folder paths, machine names or personal file and folder names. That covers code, scripts, docs, tests, sample data, comments and build settings such as bundle identifiers. Building or running the app must never require personal information.
- No Claude Code watermarks or attribution: no `Co-Authored-By: Claude` trailers or "Generated with Claude Code" lines in commits, pull requests, releases or files.
- Save deferred or prospective work as a plan in the private repository's `planned_work/jata/`, not in this folder.
- This app's own `.github/workflows` don't run: GitHub Actions are switched off in the public repository, and inside the private repository only the root `.github/` is read.
