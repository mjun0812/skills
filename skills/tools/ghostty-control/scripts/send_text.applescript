-- Paste text into a Ghostty terminal and press Enter.
-- usage: osascript send_text.applescript <terminal-id> <text> [--no-enter]

on run argv
	if (count of argv) < 2 then error "usage: osascript send_text.applescript <terminal-id> <text> [--no-enter]" number 2
	set termId to item 1 of argv
	set body to item 2 of argv
	set pressEnter to true
	if (count of argv) > 2 then
		if item 3 of argv is not "--no-enter" then error "unknown option: " & (item 3 of argv) number 2
		set pressEnter to false
	end if
	if application "Ghostty" is not running then error "Ghostty is not running" number 1
	tell application "Ghostty"
		set target to terminal id termId
		input text body to target
		-- `input text` is a paste, so a newline inside the text does not run the command.
		if pressEnter then send key "enter" to target
	end tell
end run
