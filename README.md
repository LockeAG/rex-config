# rex-config

My setup for [Rex](https://www.superlogical.com/rex), the terminal multiplexer from Superlogical.

I used tmux for years, then moved about fifty long-running programs to Rex, most of them AI coding agents. With that many, the hard part isn't finding a tab. It's knowing which one needs me. So `Cmd+K` puts those first:

```text
●  shop › checkout            blocked 4m
────  Done  ────
✓  blog › deploy              done 2m
────  Working  ────
◐  shop › tests               working
────  Sessions  ────
blog
shop
────  Other tabs  ────
blog › notes
```

Press Enter and I'm in the tab that has been stuck. The tmux habits still work too: `Ctrl+A`, then a letter.

This is what works for me, shared in case parts of it help you. Take what you like and change the rest.

## Try it

You need a Mac with Rex. I use 1.0.1 and 1.0.2, with fish as my shell. [zoxide](https://github.com/ajeetdsouza/zoxide) is worth having, because it fills the folder lists.

These commands are for fish. If you already have a Rex config, back it up first.

```fish
git clone https://github.com/LockeAG/rex-config ~/src/rex-config
mkdir -p ~/.config/rex
for f in ~/src/rex-config/*.lua
    ln -s $f ~/.config/rex/
end
rex config reload
```

Switching tabs uses the `rex` command at `~/.local/bin/rex`. If yours is somewhere else, link it there:

```fish
mkdir -p ~/.local/bin
ln -s (command -v rex) ~/.local/bin/rex
```

Do you use Rex on two Macs? Install this on both. Each Mac runs its own copy.

## The keys I use most

| Key | What happens |
| --- | --- |
| `Cmd+K` | Find any session or tab, the ones that need you first |
| `Cmd+M` | The same, for the tabs of this session. Type a new name to open a new tab |
| `Cmd+S` | Rex's own activity view, which updates while it's open |
| `Cmd+B` | Go back to where you were, even on another Mac |
| `Cmd+G` | Jump to a folder |
| `Cmd+1` to `Cmd+9` | Go to that tab |
| ``Cmd+` `` | A scratch shell on top of everything. Press again to hide it; it keeps running |
| `Cmd+Z` | Zen mode: the current pane alone, in a centred column. Press again to leave |
| `Cmd+Shift+R` | Reload the config after a change |

`Ctrl+A ?` opens Rex's own list of shortcuts.

<details>
<summary><b>All the direct keys</b></summary>

| Key | What happens |
| --- | --- |
| `Cmd+T` | New tab |
| `Cmd+[` / `Cmd+]` | Previous / next tab. `Ctrl+Alt+K` / `Ctrl+Alt+J` do the same |
| `Ctrl+Alt+Shift+K` / `Ctrl+Alt+Shift+J` | Move the tab back / forward |
| `Cmd+Shift+B` | Last tab |
| `Cmd+N` or `Cmd+Shift+N` | New session |
| `Cmd+D` / `Cmd+Shift+D` | Split right / down |
| `Cmd+arrows` | Move between panes |
| `Cmd+Shift+arrows` | Resize the pane |
| `Cmd+Shift+Z` | Zoom the pane |
| `Cmd+Shift+X` | Close the pane |
| `Cmd+Shift+C` | Copy mode |
| `Cmd+Alt+Up` / `Cmd+Alt+Down` | Previous / next prompt |
| `Cmd+Shift+S` | Sidebar |
| `Cmd+Shift+A` or `Cmd+Shift+O` | Activity sidebar |
| `Cmd+Alt+Shift+O` | Find a note |
| `Cmd+E` | Scripts waiting for my approval |
| `Cmd+J` / `Cmd+Shift+W` | Send `Alt+J` / `Alt+W` to the shell |

</details>

<details>
<summary><b>All the keys after <code>Ctrl+A</code></b></summary>

Press `Ctrl+A`, let go, then press the key. `Ctrl+A` twice sends a real `Ctrl+A`.

| Key | What happens |
| --- | --- |
| **Panes** | |
| `h j k l` | Move left, down, up, right |
| `H J K L` | Resize |
| `[` / `]` | Previous / next pane |
| `\|` / `_` | Split right / down |
| `+` | Zoom |
| `Z` | Zen mode |
| `x` | Close |
| **Tabs** | |
| `c` | New tab |
| `m` | Find a tab |
| `r` | Rename |
| `Ctrl+[` / `Ctrl+]` | Previous / next tab |
| `Ctrl+0` | Last tab |
| `Shift+Left` / `Shift+Right` | Move the tab |
| `X` | Close |
| **Sessions** | |
| `o` | Find a session or tab |
| `s` | Rex's own session switcher |
| `b` | Go back |
| `Ctrl+C` | New session |
| `R` | Rename |
| `Q` | Close |
| **Tools** | |
| `` ` `` | Scratch shell |
| `v` | Copy mode |
| `Ctrl+S` | Sidebar |
| `A` | Activity sidebar |
| `n` | Find a note |
| `e` | Scripts waiting for my approval |
| `G` | GitHub runs |
| `g` | Jobs and steps of one GitHub run |
| `Alt+K` | Find a kubectl command |
| `Ctrl+L` | Clear the screen |
| `Ctrl+R` | Reload the config |
| `?` | Show Rex's shortcuts |

</details>

## Reading the lists

| Mark | Meaning |
| --- | --- |
| `●` | Stuck or failed |
| `✓` | Finished in the last half hour |
| `◐` | Working |

The marks come from the programs themselves, which [report their status to Rex](https://www.superlogical.com/rex/docs). A program that doesn't report simply has no mark.

Rex's list has no headings, so the divider lines are ordinary rows. Press Enter on one and it opens the first item below it.

## Make it yours

**Folders.** The command palette has a "Session: name" entry for each project folder, which opens or creates its session. My folders are `~/Development` and `~/Server`. Change `roots` and `extra` at the top of `projects.lua`. The folder list on `Cmd+G` has the same two, inside the `sd` action in `actions.lua`.

**Personal tools.** These need something of mine or something extra installed. Delete the ones you don't want, along with their keys:

| Tool | Needs |
| --- | --- |
| Notes | An Obsidian vault and `obsidian-cli`. Set `vault` in `actions.lua` |
| kubectl commands | A Markdown file with your commands. Set `cheatsheet` in `actions.lua` |
| GitHub runs | [gha](https://github.com/LockeAG/gha), a small tool I made |
| Scripts to approve | jikko, a tool of mine that isn't public. My agents leave scripts in a folder, and I read each one before it runs. I left the menu in as an example of a list built from a shell command |
| Tokyo Night theme | The Ghostty app, where the theme file lives |

**Agents.** `init.lua` stops Rex from restarting Claude Code and Codex by itself. Remove the two `rex.set` lines if you'd rather it did.

**Homebrew.** The paths assume an Apple silicon Mac, so `/opt/homebrew/bin`.

## Where things are

| File | What's inside |
| --- | --- |
| `actions.lua` | The lists, the scratch shell, zen mode and the tools |
| `keys.lua` | The `Cmd` shortcuts |
| `prefix.lua` | The shortcuts after `Ctrl+A` |
| `projects.lua` | A session for each project folder |
| `init.lua` | Loads the others |

## If something looks wrong

**A list is empty or out of date when I'm connected to my other Mac.** That Mac builds the list, so it needs this config too, in the same version.

**Going to a tab does nothing.** Check that `~/.local/bin/rex` exists. The direct ways didn't work for me: Rex's own "go to tab" counted the tabs of the session I had just left, and two other calls did nothing. So the config asks the `rex` command to do it. If you know a better way, please open an issue.

**"Last tab" goes to the wrong place.** It only knows about switches made with this config's keys and lists.

## What I learned moving from tmux

**Running programs**

- A tab closes when its program exits. End the command with `; exec fish` and you get a shell instead.
- Start a program with `fish -c "status job-control full; <command>"`, so Rex sees it as the one running in the tab.
- Ask a tab what it's running and a dead one answers with an empty string, not an error.
- Pasting into Claude Code in a Rex tab sends the message at once.

**Settings and updates**

- Quitting Rex doesn't reload anything, because its server keeps running. Use `Cmd+Shift+R`.
- Updating the app doesn't restart the server either. Mine ran an old version until I used Restart Server in the command palette.
- Fonts, theme and window settings aren't in `~/.config/rex`. They're in the macOS defaults for `com.superlogical.rex`.
- If you use Stow, run `stow --no-folding rex`, or the whole folder becomes one link.

**Two Macs**

- Let the Mac that has the sessions build the list. Mine made about 155 small calls each time. On the same Mac that was instant. From another continent it took 30 seconds. Now it's one call.
- Your app has a different ID on each server. Use the wrong one and you get "client target not found".
- Rex's built-in Tailscale connects the app, not the rest of your Mac. Without the Tailscale app, `rex -S <host>` can fail with "no such host".

**Writing your own scripts**

- Inside a Rex tab, `rex` only looks in that tab's session. To reach others, start with `env -u REX_SESSION -u REX_BLOCK rex …`.
- `rex.exec.session` turns tab characters into spaces. Separate your fields with something you can see.
- Every row in a list needs its own ID. One repeated or empty ID and newer versions of Rex refuse the whole list.
- zoxide can return `/`, which has no folder name. Skip it.

## Thanks

To the Superlogical team, for Rex. This is a copy of the Rex part of my dotfiles, and I update it from there. Questions and ideas are welcome in the issues.
