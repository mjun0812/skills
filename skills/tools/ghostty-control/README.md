# ghostty-control

[日本語](README_ja.md)

Controls Ghostty windows, tabs, and terminals (split panes) on macOS via AppleScript (`osascript`). It creates and closes splits, moves the focus between them, and resizes or zooms them. It creates, switches, and renames tabs and windows. It also reads what a terminal shows, sends a command to a terminal, and checks the result.

Use it when the request names ghostty. Also use it when instructions such as `CLAUDE.md` or `AGENTS.md` make Ghostty the target of pane and tab requests that name no terminal. Do not use it for pane or tab requests that fit neither case. Do not use it to operate wezterm, tmux, or Herdr. Do not use it to change Ghostty's own settings (config or keybinds) or to operate Ghostty on Linux.

## Usage

- "Split the ghostty pane"
- "Run a command in another ghostty pane"

```text
Split the ghostty pane to the right
Run make build in the next ghostty pane
```

## Behavior

- Every run starts with `scripts/list.applescript` to get the window, tab, and terminal layout and IDs. If that fails (Ghostty is not running, the macOS Automation permission is missing, or `macos-applescript = false` is set), it reports the failure and stops.
- Every operation names its target with `terminal id` or `window id`. Positional references such as `front window` or `focused terminal` are not used, because the user's own actions change what they point to. Relative targets such as "the next pane" are resolved with `goto_split`.
- It does only what was asked. It does not close terminals, move focus, or change the layout unless asked.
- Only non-destructive commands are sent to other terminals without confirmation. Commands that delete, kill, push, or deploy are confirmed first. `close` targets only terminals and tabs created in the session; anything else is confirmed first.
- Before sending to a terminal it did not create, it reads the terminal and checks that the shell is waiting at an empty prompt. If another program is running or the prompt has unsent input, it asks instead of sending.
- `split` and `goto_split` move the focus within the tab. `new window` / `new tab` / `close tab` / `focus` / `activate window` bring Ghostty to the front. Unless a move was requested, it returns the focus to the original frontmost app and terminal when done.
- Commands are sent with `scripts/send_text.applescript`. Ghostty's `input text` is a paste, so a newline in the text does not run the command; the script presses Enter after the text.
- Results are read with `scripts/read_text.applescript`. Ghostty has no way to return terminal text directly, so the script has Ghostty write the text to a temporary file and receives the path through the clipboard, which it saves and restores. For programs on the alternate screen (TUIs, coding agents) only the current screen comes back, so when earlier output is needed it has the program write to a file and reads that.
- Completion of a long-running command is detected when the terminal's `pid` (the foreground process) returns to the shell's PID, and the exit code is read from a marker appended to the command (e.g. `__GHOSTTY_DONE_0__`).
- The final report lists the operations performed and the terminal and tab IDs created or operated on. When a command was sent, it also includes the result verified by reading the terminal.

## Dependencies

- Ghostty 1.4 or later on macOS (the verified commands are in [references/applescript_reference.md](references/applescript_reference.md))
- `osascript` (ships with macOS)
- The Automation permission that lets the calling app control Ghostty

See [SKILL.md](SKILL.md) for the detailed steps.
