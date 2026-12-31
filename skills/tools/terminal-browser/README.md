# terminal-browser

[日本語](README_ja.md)

Shows web pages and local HTML files to the user with [terminal-browser](https://github.com/zenbu-labs/terminal-browser), a browser drawn inside a terminal pane, and drives the open tab.

It is used when you name terminal-browser explicitly, or when a tab that is open in terminal-browser is read or operated. Browser work that does not mention terminal-browser (fetching data, testing, automation, operations in the user's Chrome) is out of scope.

## Usage

- "terminal-browserで `http://localhost:3000` を開いて"
- "このHTMLをterminal-browserで横に出して"
- "terminal-browserで開いているタブのフォームに入力して送信して"

## Behavior

- A page is opened beside the agent's pane with `terminal-browser open <URL or path> --split right`. If a browser is already open there, the page is added to it as a new tab.
- The tab is driven with `terminal-browser action -- <command>`. The commands are the same as the agent-browser CLI.
- After the last action, `terminal-browser action done` is run to clear the indicator that the tab shows while the agent is acting on it.
- Command options are not listed in the skill. They are looked up with `terminal-browser <command> --help`, so that they match the installed version of terminal-browser.
- A browser that was opened is left open unless you ask to close it.

## Dependencies

- `terminal-browser` CLI
- A terminal that supports the kitty graphics protocol (Ghostty, Rex, kitty, WezTerm, and others)

## Source

Based on the skill bundled with terminal-browser ([`skill/terminal-browser`](https://github.com/zenbu-labs/terminal-browser/tree/main/skill/terminal-browser), MIT License). The bundled skill is generated at release time by embedding the `--help` output, so this skill refers to `--help` instead.
