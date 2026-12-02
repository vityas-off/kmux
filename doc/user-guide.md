# Kmux User Guide

This guide covers what the [README](../README.md) leaves out: how workspace
restoration works and how to reset it, the agent status integration, assigning
a global shortcut, the known limitations of the alpha, and what to include in a
bug report.

## Workspace Restoration

When Kmux starts, it restores the projects from its last run: their order,
titles, and icons, the active project, and the width of the project rail.
Every project gets back its tabs, split layouts, and active tab, and every
terminal its working directory, profile, tab title and colors, encoding, and
badge.

Temporary profile changes are not saved. A terminal started with
`-p property=value`, opened from a `--tabs-from-file` entry, or changed with
`kmuxprofile` comes back with the profile those changes were applied to: the
one named with `--profile` or in the tabs file, otherwise the default profile.
The terminal state listed above, such as the tab title and colors, is kept,
but other changed properties return to the profile's values. For example,
after `kmux -p TerminalMargin=3` the restored terminal uses the profile's
margin again.

Restoration recreates terminals; it does not checkpoint running processes.
Every restored terminal starts a new process:

- A terminal that ran your shell starts a new shell in the saved directory.
  Programs you started from that shell, such as editors, `ssh`, builds, Claude
  Code, or Codex, are not started again, and scrollback is not restored. Resume
  an agent conversation yourself, for example with `claude --continue` or
  `codex resume`.
- A terminal that was opened with a command, for example `kmux -e htop` or a
  profile with a custom command, runs that command again, but only if it was
  still running when Kmux closed.
- A finished command is not saved, even if `--hold` kept its tab open, so it
  never runs again by accident.

Projects that were in the background start their terminals when you first open
them after a restart.

Kmux saves the workspace when you close its window, before it asks whether to
close several open terminals, and when the desktop session ends. If Kmux
crashes or is killed, the next start restores the workspace from the last
save.

When you log out with several terminals open, Kmux asks whether to close them
and holds the logout until you answer. The workspace is already saved at that
point. If you check **Do not ask again** in that question, Kmux stops asking on
every close, which also lets logouts continue without it.

### Resetting Workspace State

The workspace state is stored in `~/.local/state/kmuxstaterc`
(`$XDG_STATE_HOME/kmuxstaterc` if `XDG_STATE_HOME` is set). Kmux skips saved
tabs it cannot use and opens a new shell in a project that has none left. If
the restored workspace is still broken, reset it:

1. Quit Kmux. It writes the file again when its window closes.
2. Move the file aside rather than deleting it, so it can be attached to a bug
   report:

   ```sh
   mv ~/.local/state/kmuxstaterc ~/.local/state/kmuxstaterc.old
   ```

3. Start Kmux. It opens with a single new project.

This also resets the saved window size. Settings (`~/.config/kmuxrc`),
profiles, color schemes, and custom project icons (`~/.local/share/kmux`) are
kept.

## Agent Status Integration

Programs in Kmux terminals can report their own state, and Kmux shows it on the
terminal tab and in the project rail: whether a program works, waits for you,
or stopped at a usage limit. Codex 0.164 or later, current versions of Claude
Code, OpenCode 2.2 or later, and Pi 1.1 or later report their state with the
[OSC 7501 program status sequence](https://www.superlogical.com/rex/docs/build/program-status),
and so can any other program. This needs no setup, and it also works for agents
that run on another machine over SSH. OpenCode 1 needs a plugin; see
[OpenCode](#opencode).

| Status | Project rail | Meaning |
| --- | --- | --- |
| Running | `run` | The program works. Background agents and tasks that it started, such as a dev server, do not count once its turn ends. |
| Needs input | `!` | The program asks for permission, an answer, or a sign-in. |
| Idle | `idle` | The program waits for its next instruction: its work ended, failed, or was interrupted. |
| Rate limit reached | amber clock | The agent stopped at a usage limit. |

The terminal tab shows the same status as an icon, and the tooltips of the tab
and the project spell it out. When several programs in a tab or project report a
status, the most urgent one is shown: needs input, then running, then the
usage limit, then idle.

A project that is not active is marked when one of its programs needs input,
stops at a usage limit, or ends its work with a result that you have not seen
yet. `Ctrl+Alt+A` switches to the next marked project.

Claude Code reports its state only after Kmux answers its support query, and it
then leaves the spinner out of the terminal title. When a program exits without
withdrawing its status, for example after a crash, Kmux removes the status once
the shell returns to the foreground or prints a new prompt. Agent statuses also
have some [known limitations](#known-limitations).

When a turn of Claude Code ends while background shells or agents that it
started still run, Claude Code keeps reporting itself as working until its next
turn. Its [hooks](#claude-code-hooks) tell Kmux when such a turn ends and when
the next one starts, so the project shows `idle` and is marked as having a new
result.

### Usage Limits

Agents report a stop at a usage limit like any other end of work, so Kmux
learns about the limit in other ways. The clock remains until the agent starts
new work or exits, or, for Codex, until the limit resets.

Claude Code tells Kmux about it through its hooks; see
[Claude Code Hooks](#claude-code-hooks).

For Codex, after a failed turn Kmux asks the Codex in that terminal for the
usage limits of its signed-in account. Codex keeps working on credits after its
included usage runs out, and Kmux then shows no clock. When Codex has stopped,
the project tooltip shows when the limit resets. At that time the clock gives
way to the idle status and the project is marked, because Codex can work again.

### Claude Code Hooks

Kmux uses three Claude Code hooks for what OSC 7501 cannot express: `Stop` and
`StopFailure` report a stop at a usage limit, and `Stop` with
`UserPromptSubmit` tell when a turn ends with background tasks running and when
the next turn starts. Inside Kmux terminals, the `claude` command runs through a
Kmux helper. The helper installs or repairs these hooks in
`~/.claude/settings.json`, then starts Claude Code from the rest of `PATH`. Set
`KMUX_CLAUDE_HOOKS_DISABLED=1` to start Claude Code without updating the hooks.
The hooks can also be managed explicitly:

```sh
kmux-agent-hooks install claude
kmux-agent-hooks status claude
kmux-agent-hooks uninstall claude
```

### OpenCode

OpenCode 2.2 or later reports whether it works or waits for you. It ends a turn
as idle instead of reporting a result, so a finished turn does not mark its
project ([opencode#60411](https://github.com/anomalyco/opencode/issues/60411)).
The [opencode-rex-status](https://github.com/martinmiglio/opencode-rex-status)
plugin adds the result. It is written for the Rex terminal and runs elsewhere
only with its `force` option: install it as its README describes, then list it
in `~/.config/opencode/cli.json` with that option:

```json
{
  "plugins": [
    { "package": "./tui-plugins/opencode-rex-status", "options": { "force": true } }
  ]
}
```

When one OpenCode terminal runs several sessions at once, the plugin reports
the result only once none of them works, and only then is the project marked.

OpenCode 1 does not report its state. The
[@kodein/opencode1-osc-7501](https://github.com/KodeinKoders/opencode1-osc-7501)
plugin reports it for each OpenCode session, including finished turns. Add it
to `~/.config/opencode/opencode.json`, and OpenCode installs it on its next
start:

```json
{
  "plugin": ["@kodein/opencode1-osc-7501"]
}
```

Both plugins come from their own authors; Kmux does not install or update
them.

### Other Programs and Scripts

Any program can report its state with OSC 7501, for example
`printf '\033]7501;state=working:app=build\033\\'` at the start of a long
job and `state=done` at its end. Tools and scripts that cannot write escape
sequences to the terminal can set its status with `kmux-project-status`, for
example `kmux-project-status running` at the start of a long job and
`kmux-project-status needsInput` when it waits for you.
`kmux-project-status rateLimited` reports a stop due to a rate limit, and
`kmux-project-status none` clears the status. A status that a program reports
with OSC 7501 takes precedence.

### System Sleep

By default, Kmux prevents automatic system sleep while at least one program
reports that it is running. Sleep is allowed again when all programs become
idle, wait for input, or stop at a usage limit. This behavior can be disabled
in the General settings.

### Shift+Enter

Kmux intentionally changes Konsole's default `Shift+Enter` binding to send a
newline (`\n`). This enables multiline input in terminal coding agents such as
Claude Code. See [Configuring Shift+Enter for Claude Code in
Konsole](https://www.reddit.com/r/ClaudeAI/comments/1nuvtwv/configuring_shiftenter_for_claude_code_in_konsole/)
for background and manual configuration details. Users who need Konsole's
upstream behavior can select or customize another key binding in the active
profile's Keyboard settings.

### Upgrading From an Earlier Version

Kmux versions before the OSC 7501 integration installed Codex hooks and a
`codex` helper, which started Codex without its shared background server. Kmux
no longer uses either. After upgrading:

- remove the Codex hooks with `kmux-agent-hooks uninstall codex`. Until then
  they do no harm: Kmux ignores them;
- if you installed Kmux with `cmake --install`, delete the old helper files,
  because an installation does not remove files that the new version no longer
  installs: `bin/kmux-codex` and `kmux/agent-shims/codex` in the libexec
  directory, both under the installation prefix (for example
  `/usr/local/lib/libexec/kmux/agent-shims/codex`). Otherwise `codex` inside
  Kmux still starts through the old helper, which reports a failure to install
  hooks and starts Codex without its shared background server. Packages, such
  as the AUR packages, remove these files themselves;
- restart Claude Code and Codex sessions that were started before the upgrade,
  because Claude Code asks whether the terminal supports OSC 7501 only when it
  starts.

## Global Shortcut

Kmux does not claim a global shortcut by default: Konsole already uses
`Ctrl+Alt+T`, and only one application can own it. To open Kmux from the
keyboard, open **System Settings → Keyboard → Shortcuts**, select **Kmux**, and
assign a shortcut to its **Kmux** entry, which starts Kmux, or to **New Tab**.
To use `Ctrl+Alt+T`, remove it from Konsole first.

## Known Limitations

Kmux is alpha software. It may still contain bugs that lose the saved workspace
or show a status, notification, or new tab in the wrong project.

- Kmux uses a single main window. Starting `kmux` while it is running opens a
  new tab in the active project. There is no New Window action, and tabs and
  split views cannot be detached into separate windows.
- Restoration recreates terminals but does not checkpoint running processes;
  see [Workspace Restoration](#workspace-restoration).
- The workspace is saved only when you close the window or the desktop session
  ends, not while you work.
- The format of the saved workspace may change between alpha releases without
  migration. If an upgrade restores projects incorrectly,
  [reset the workspace state](#resetting-workspace-state).
- Agents that run inside a terminal multiplexer such as tmux, screen, or
  Zellij show no status: the multiplexer does not pass OSC 7501 through to
  Kmux. Agent versions that do not report OSC 7501, such as Codex before 0.164,
  show no status either.
- OpenCode 2 terminals that run in the same directory share one tab strip by
  default, and each reports the status of every session in it, so they all
  show the same status
  ([opencode#63134](https://github.com/anomalyco/opencode/issues/63134)).
  `"tabs": { "mode": "off" }` in `~/.config/opencode/cli.json` keeps their
  statuses apart, at the cost of OpenCode's tab strip.
- Codex usage limits are read only from a Codex that runs on the same Linux
  machine as Kmux, not over SSH.
- Claude Code usage limits, the end of a Claude Code turn with background
  tasks, `kmux-project-status`, and sleep inhibition require a build with DBus
  support. Without the hooks, for example with `KMUX_CLAUDE_HOOKS_DISABLED=1`,
  a Claude Code turn that leaves background tasks running shows `run` until the
  next turn ends.
- The embeddable terminal part, `kmuxpart`, provides plain terminals without
  the project rail. Applications such as Dolphin and Kate continue to embed
  Konsole's own part.
- The project rail, project icons, and agent statuses are available in English
  only. The rest of the interface uses the translations inherited from Konsole.
- Kmux is tested mainly on Arch Linux and KDE Linux with Plasma on Wayland. The
  X11 integration is built but has had less testing.

## Reporting Problems

Report bugs with the bug report form in
[GitHub Issues](https://github.com/vityas-off/kmux/issues/new/choose); it asks
for the Kmux version, your system, and how Kmux was installed.

For a restore problem, a copy of `~/.local/state/kmuxstaterc` helps. Review it
before attaching it: it contains your project titles, working directories, and
the commands, arguments, and profile environment variables of your terminals.

To collect debug output, quit Kmux and start it from another terminal with
`QT_LOGGING_RULES='io.github.vityas_off.kmux*.debug=true' kmux`. For a problem with
an agent status, the output includes what each terminal reports, in lines that
start with "Program status of session".
