# rex-config

A configuration for [Rex](https://www.superlogical.com/rex), Superlogical's terminal multiplexer. It grew out of a move from tmux, so the keys keep tmux habits: a `Ctrl+A` prefix, `h j k l` to move between panes, and a picker for tabs. Most things also have a direct `Cmd` shortcut.

It's tested on Rex 1.0.1 and 1.0.2 on macOS, with fish as the shell.

> **Disclaimer:** this is my workflow, and it's what works for me. It's shared in case parts of it help with yours. Take what's useful and change the rest.

## Files

| File | What it does |
| --- | --- |
| `init.lua` | Loads the other four files. |
| `actions.lua` | Custom actions: the session, tab and directory pickers, a scratch shell, zen mode, GitHub runs and a few personal tools. |
| `keys.lua` | Direct shortcuts, mostly `Cmd`. |
| `prefix.lua` | tmux-style shortcuts after `Ctrl+A`. |
| `projects.lua` | One "Session: name" action per project folder, to open or create a session for it. |

## Install

You need Rex and [zoxide](https://github.com/ajeetdsouza/zoxide). The pickers are Rex's own, so fzf and jq are no longer needed. A few actions call other tools; see Make it yours.

```fish
git clone <this repo> ~/src/rex-config
mkdir -p ~/.config/rex
for f in ~/src/rex-config/*.lua
    ln -s $f ~/.config/rex/
end
rex config reload
```

After that, `Cmd+Shift+R` reloads the config. If you use Rex on two Macs, install it on both: each one runs its own copy.

If you used the fzf version from October, remove its links from `~/.config/fish/functions/`: `rex-windows.fish`, `rex-sessions.fish` and `rex-status.fish`.

## Keys

### Direct

| Key | Does |
| --- | --- |
| `Cmd+1` … `Cmd+9` | Go to tab N in the current session |
| `Cmd+[` / `Cmd+]` | Previous / next tab |
| `Cmd+Shift+B` | Last tab |
| `Cmd+M` | Tab picker |
| `Cmd+T` | New tab |
| `Cmd+D` / `Cmd+Shift+D` | Split right / down |
| `Cmd+Shift+X` | Close pane |
| `Cmd+Shift+Z` | Zoom pane |
| `Cmd+Z` | Zen mode |
| ``Cmd+` `` | Scratch shell |
| `Cmd+arrows` / `Cmd+Shift+arrows` | Focus / resize panes |
| `Cmd+K` | Session and tab picker |
| `Cmd+S` | Rex's activity view |
| `Cmd+B` | Back, across sessions and Macs |
| `Cmd+G` | Directory picker |
| `Cmd+E` | jikko queue |
| `Cmd+Alt+Shift+O` | Notes picker |
| `Cmd+N` | New session |
| `Cmd+Shift+S` | Sidebar |
| `Cmd+Shift+A` | Activity sidebar |
| `Cmd+Shift+C` | Copy mode |
| `Cmd+Alt+Up` / `Cmd+Alt+Down` | Previous / next prompt |
| `Cmd+Shift+R` | Reload config |

### After the `Ctrl+A` prefix

Press `Ctrl+A`, let go, then the key. `Ctrl+A` twice sends a real `Ctrl+A`.

| Key | Does |
| --- | --- |
| `h j k l` | Focus pane left, down, up, right |
| `H J K L` | Resize pane |
| `[` / `]` | Previous / next pane |
| `\|` / `_` | Split right / down |
| `x` | Close pane |
| `+` | Zoom pane |
| `Z` | Zen mode |
| `` ` `` | Scratch shell |
| `c` | New tab |
| `X` | Close tab |
| `r` | Rename tab |
| `m` | Tab picker |
| `Ctrl+0` | Last tab |
| `Shift+Left` / `Shift+Right` | Move tab |
| `o` | Session and tab picker |
| `s` | Rex's built-in session switcher |
| `b` | Back, across sessions and Macs |
| `Ctrl+C` | New session |
| `R` | Rename session |
| `Q` | Close session |
| `v` | Copy mode |
| `n` | Notes picker |
| `e` | jikko queue |
| `g` | Jobs and steps of a GitHub run |
| `G` | GitHub runs |
| `Alt+K` | kubectl commands |
| `?` | Rex's key hints |
| `Ctrl+L` | Clear the screen |
| `Ctrl+R` | Reload config |

## Actions

**Session and tab picker** (`Cmd+K`). Every session and every tab in one list, in groups: Needs you, Done, Working, Sessions, Other tabs. Tabs that are blocked or failed come first, so when something needs me, `Cmd+K` then Enter goes straight to it. Type to filter by session or tab name.

**Tab picker** (`Cmd+M`). The same groups for the current session, with each tab's number as `Cmd+1` to `Cmd+9` reach it. If nothing matches, Enter opens a new tab with what you typed as its name.

**Marks.** `●` is blocked or failed, `✓` is done and `◐` is working, from the status programs report to Rex ([OSC 7501](https://www.superlogical.com/rex/docs)). Rex keeps a "done" until the program replaces it, so after half an hour it leaves the Done group.

**Dividers.** Rex's picker has no sections, so the group names are ordinary rows. Enter on one opens the first item below it.

**Activity view** (`Cmd+S`). Rex's own, and it updates while it's open, which my pickers don't. `Cmd+K` is for finding something by name.

**Directory picker** (`Cmd+G`). Folders from zoxide, `~/Development` and `~/Server`. In a fish prompt it types the `cd`; anywhere else it opens a new tab in that folder.

**GitHub runs** (`Ctrl+A G`, `Ctrl+A g`). Recent GitHub Actions runs, or the jobs and steps of one, from my [gha](https://github.com/LockeAG/gha) tool. Enter opens the browser.

**jikko queue** (`Cmd+E`). jikko is a small tool of mine that isn't public. My coding agents leave scripts in a folder, and I read and approve each one before it runs. The picker shows what waits, what I left open, what failed and what is done. It's here as an example of a picker built from a shell command that runs on the session's own Mac.

**Go to tab N** (`Cmd+1` to `Cmd+9`). In my setup, the built-in "go to tab" counted tabs in the previously viewed session, so this action takes the Nth tab from the current session instead. See Known issues.

**Last tab** (`Cmd+Shift+B`). Jumps back to the previous tab in the session, like tmux's `last-window`. It only knows about switches made with this config's tab keys and picker.

**Scratch shell** (``Cmd+` ``). A floating shell that keeps running between uses. Press it again to hide it.

**Zen mode** (`Cmd+Z`). Floats the focused pane in a centred column. If the pane was alone in its tab, an empty backdrop pane holds the layout while it floats. Press it again to put the pane back.

**Project sessions.** In the command palette, "Session: name" opens the session for that folder, or creates it. The list comes from zoxide's 40 most used folders plus the first level of `~/Development` and `~/Server`. Edit `roots` and `extra` at the top of `projects.lua` to use your own.

## Make it yours

A few actions call personal scripts. Replace them with your own commands, or remove them:

- `vault`, `cheatsheet` and `jikko_dir`, near the top of `actions.lua`, are the paths behind the notes, kubectl and jikko pickers. Notes open through `obsidian-cli`.
- `github_runs` and `github_jobs` need `gha` in your `PATH`.
- `init.lua` stops Rex from restarting Claude Code and Codex by itself. Remove those two lines if you want it to.
- Tools are expected where Homebrew puts them on Apple silicon, `/opt/homebrew/bin`, and the `rex` command in `~/.local/bin`.
- `theme_tokyonight` reads the Tokyo Night theme from the Ghostty app.
- `Cmd+J` and `Cmd+Shift+W` send `Alt+J` and `Alt+W` for shell bindings.

## Known issues

**Both Macs need this config.** With the app connected to another Mac, the pickers ask that Mac to build the list and then to switch your app. If its copy is missing or old, the picker shows an error or an outdated list.

**Go to tab N takes a detour.** On local sessions, the action asks the server's own CLI to run "Go to Session" for the client. It takes that route because, in my setup, the more direct options didn't switch tabs on the local app:

- `client.tab.goto` counted tabs in the previously viewed session;
- queuing `session.select` on the client didn't change the tab;
- `rex.session.focus_window` didn't either.

This may change, and there may be a better way I've missed. If you know one, an issue would be very welcome.

## Lessons from moving off tmux

I moved about fifty long-running terminal programs, mostly AI coding agents, from tmux to Rex. These notes might save someone else some time.

- **A tab's command has no shell behind it.** When the program exits, the tab closes, and with `--keep-open` it freezes on the dead output. End the command with `; exec fish` and an exit drops you to a shell in the same folder.
- **Run the program in the foreground.** A tab started as `fish -c "status job-control full; <command>"` puts the program in the foreground, so Rex and your scripts see it as the tab's running process.
- **A dead tab can look alive.** If you ask a tab what runs in its foreground, a tab whose program has exited answers with an empty string, not an error. Check for the empty string.
- **The CLI looks blocks up in your own session.** Inside a Rex tab, `rex` uses `$REX_SESSION`, so `-b <block>` from another session reads "not found". Scripts that work across sessions should drop it first, for example `env -u REX_SESSION -u REX_BLOCK rex …`.
- **The server outlives the app.** Quitting Rex doesn't reload anything. Config changes need `rex config reload` or `Cmd+Shift+R`.
- **Appearance isn't in `~/.config/rex`.** Fonts, theme and window settings live in macOS defaults under `com.superlogical.rex`. To copy them to another Mac, export and import that domain while Rex is quit.
- **The app reaches a remote host, the CLI may not.** Rex's built-in Tailscale gives the app a route, but macOS itself isn't on the tailnet. Without the Tailscale app, `rex -S <host>` fails with "no such host".
- **Pastes submit at once in some programs.** Pasting into Claude Code in a Rex tab sends the message immediately. Don't use a paste to test what's in a prompt.
- **Stow folds the folder.** `stow rex` can turn `~/.config/rex` into a single link to the repo. Use `stow --no-folding rex` to get one link per file.
- **A client ID is only good on one server.** The same app has a different ID on every Rex server it connects to. A script that runs on a remote host and names your app by its local ID gets "client target not found".
- **Let the Mac that owns the sessions build the list.** My session picker made about 155 calls per key press. On the same Mac that took no time. From a laptop on another continent it took 30 seconds, which is also Rex's limit for an action. Now the laptop makes one call and the host does the loop.
- **Tabs turn into spaces.** The output of `rex.exec.session` comes back without its tab characters, so splitting lines on `\t` finds nothing. Use a character you can see.
- **Picker IDs must be unique.** Newer Rex versions reject the whole list if two items share an ID or one is empty.
- **Updating the app doesn't restart its server.** Mine kept running an old version until I used Restart Server in the command palette.
- **zoxide can hold `/`.** That path has no folder name to use as a label, which crashed `projects.lua` until it skipped the entry.

## Updates

This repo is a copy of the Rex part of my dotfiles, and I update it from there. Issues and suggestions are welcome. Thanks to Superlogical for Rex.
