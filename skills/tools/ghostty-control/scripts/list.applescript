-- Print every Ghostty window, tab, and terminal with its ID, one per line.
-- usage: osascript list.applescript

on run argv
	-- `tell application` would launch Ghostty when it is not running.
	if application "Ghostty" is not running then error "Ghostty is not running" number 1
	set selfTty to do shell script "p=$$; while [ \"$p\" -gt 1 ]; do t=$(ps -o tty= -p \"$p\" | tr -d ' '); case \"$t\" in '' | '??') p=$(ps -o ppid= -p \"$p\" | tr -d ' ') ;; *) echo \"/dev/$t\"; exit ;; esac; done; true"
	set frontApp to POSIX path of (path to frontmost application)
	-- Inside the Ghostty tell block, `tab` means the tab class.
	set sep to character id 9
	set out to "front_app" & sep & frontApp & linefeed
	tell application "Ghostty"
		set frontWindowId to ""
		if (count of windows) > 0 then set frontWindowId to id of front window
		repeat with w in windows
			set out to out & "window" & sep & (id of w) & sep & "front=" & ((id of w) is frontWindowId) & sep & (name of w) & linefeed
			repeat with t in tabs of w
				set focusedId to id of focused terminal of t
				set out to out & "  tab" & sep & (id of t) & sep & "index=" & (index of t) & sep & "selected=" & (selected of t) & sep & (name of t) & linefeed
				repeat with term in terminals of t
					set termTty to tty of term
					set out to out & "    terminal" & sep & (id of term) & sep & "focused=" & ((id of term) is focusedId) & sep & "self=" & (termTty is selfTty) & sep & "tty=" & termTty & sep & "pid=" & (pid of term) & sep & "cwd=" & (working directory of term) & sep & (name of term) & linefeed
				end repeat
			end repeat
		end repeat
	end tell
	return text 1 thru -2 of out
end run
