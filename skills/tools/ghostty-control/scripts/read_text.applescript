-- Print the last lines of a Ghostty terminal (scrollback followed by the visible screen).
-- usage: osascript read_text.applescript <terminal-id> [<max-lines>]

on run argv
	if (count of argv) < 1 then error "usage: osascript read_text.applescript <terminal-id> [<max-lines>]" number 2
	set termId to item 1 of argv
	set maxLines to 100
	if (count of argv) > 1 then set maxLines to (item 2 of argv) as integer
	if application "Ghostty" is not running then error "Ghostty is not running" number 1
	tell application "Ghostty" to set target to terminal id termId

	-- Ghostty can hand over the terminal text only as a file whose path it puts on the
	-- clipboard, so the clipboard is saved here and restored below.
	set hadClipboard to true
	try
		set saved to the clipboard as record
	on error
		set hadClipboard to false
	end try
	set sentinel to "ghostty-control-" & (do shell script "uuidgen")
	set the clipboard to sentinel
	tell application "Ghostty" to set performed to perform action "write_screen_file:copy" on target
	set dumpPath to sentinel
	repeat 30 times
		set dumpPath to the clipboard as text
		if dumpPath is not sentinel then exit repeat
		delay 0.1
	end repeat
	if hadClipboard then
		set the clipboard to saved
	else
		set the clipboard to ""
	end if

	if not performed then error "Ghostty refused write_screen_file" number 1
	-- Ghostty writes no file when the terminal has no text.
	if dumpPath is sentinel then return ""
	if dumpPath does not end with "/screen.txt" then error "unexpected dump path: " & dumpPath number 1
	set dumpText to do shell script "tail -n " & maxLines & " " & quoted form of dumpPath without altering line endings
	do shell script "rm -f " & quoted form of dumpPath & "; rmdir " & quoted form of (text 1 thru -12 of dumpPath) & " 2>/dev/null; true"
	if dumpText ends with linefeed then set dumpText to text 1 thru -2 of dumpText
	return dumpText
end run
