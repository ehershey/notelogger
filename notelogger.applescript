-- Open a note and log text under a heading for the current date.
-- Add the heading directly under the title if it's not already there.
--
on run argv
	-- Configuration
	set targetNoteName to "Log"

  set mainEventName to item 1 of argv
  set modifierSuffix to item 2 of argv
  set overrideTime to item 3 of argv

set the clipboard to ""

-- Build today's date string (YYYY-MM-DD)
set today to (current date)
set y to text -4 thru -1 of ("0000" & (year of today))
set m to text -2 thru -1 of ("00" & ((month of today) as integer))
set d to text -2 thru -1 of ("00" & (day of today))
set dateString to y & "-" & m & "-" & d

-- Build yesterday's and a "previous date" sentinel Ñ we detect any date line
-- by searching for the next date after today's section instead
-- (We'll handle this via Find logic below)

-- Build time string (e.g. "2:05pm")
set h to hours of today
set mins to minutes of today
set ampm to "am"
if h ³ 12 then
	set ampm to "pm"
	if h > 12 then set h to h - 12
end if
if h = 0 then set h to 12
set minStr to text -2 thru -1 of ("00" & mins)
set timeString to (h as text) & ":" & minStr & ampm

set entryText to "FAKE " & mainEventName & " " & modifierSuffix & " at " & timeString

log "inited"


-- Open Notes and navigate to the note
tell application "Notes"
	show note targetNoteName
	activate
	log "activated notes app"

	-- set targetNote to missing value
	-- repeat with acc in accounts
	-- repeat with fol in folders of acc
	-- repeat with n in notes of fol
	-- if name of n = targetNoteName then
	-- set targetNote to n
	-- exit repeat
	-- end if
	-- end repeat
	-- if targetNote is not missing value then exit repeat
	-- end repeat
	-- if targetNote is not missing value then exit repeat
	-- end repeat
	-- 
	-- if targetNote is missing value then
	-- display dialog "Could not find a note named \"" & targetNoteName & "\"." buttons {"OK"} default button "OK"
	-- return
	-- end if

	-- show targetNote
end tell

log "navigated to desired note"

delay 0.8

tell application "System Events"
	tell process "Notes"
		log "--- begin checking done indicator"

		log "opening find bar"
		-- Step 1: Search for today's date in the note
		keystroke "f" using command down
		log "opened find bar"
		delay 0.4
		log "entering date string in find bar"
		keystroke dateString
		log "entered date string in find bar"
		delay 0.4


		-- Check if "No results" / date not found by looking at the Find toolbar
		-- We attempt to confirm a match by pressing Return in Find
		-- If found, pressing Escape leaves cursor ON the match
		key code 36 -- Return (jump to match)
		log "pressed return"
		delay 0.3


		-- Close find bar, cursor is now on the match (or unmoved if no match)
		key code 53 -- Escape
		log "pressed escape"
		delay 0.3


		-- Get the find field value and check done indicator
		-- Unfortunately Notes doesn't expose "no results" easily via AS,
		-- so we use a clipboard trick: after find+Return, we copy selection.
		-- If it matches dateString, the date exists. If empty/different, it doesn't.
		log "pressing command-c"
		keystroke "c" using command down
		delay 0.2
		log "pressed command-c"
		log "setting variable to clipboard"
		set foundText to the clipboard
		-- set foundText to (the clipboard as text)
		log "set variable to clipboard"

		log "--- finished checking done indicator"
		log "foundText:"
		log foundText

		if foundText = dateString then
			log "date exists"
			-- -------------------------------------------------------
			-- DATE EXISTS: find the insertion point
			-- We want to insert ABOVE the next date line (YYYY-MM-DD)
			-- but BELOW today's date heading.
			-- Strategy: search forward for the NEXT date pattern after today's.
			-- We'll search for the year prefix of a date line to find any date.
			-- We search for a newline + year (e.g. "2026-") to find the next section.
			-- -------------------------------------------------------

			-- First, position cursor at end of the dateString line:
			-- The cursor/selection is currently ON dateString after Find.
			-- Move to end of that line.
			key code 124 using {command down} -- Cmd+Right = end of line
			delay 0.15

			-- Now search forward for the next date heading.
			-- We'll use Find again for the year string to locate next date block.
			-- But Find always searches from top; we need to know if there's a date BELOW.
			-- Approach: use Find for a date-like pattern, iterate until we find one
			-- that comes AFTER our current cursor position. We'll do this by
			-- finding ALL occurrences of the year and picking the right one.

			-- Simpler reliable approach:
			-- From end of today's date line, move down line by line using
			-- Down arrow, and at each line select-all of line and check clipboard.
			-- Stop when we hit another YYYY-MM-DD or end of document.

			-- Move to start of next line
			key code 125 -- Down arrow
			delay 0.1
			key code 123 using {command down} -- Cmd+Left = start of line
			delay 0.1

			set insertionFound to false
			set safetyLimit to 500 -- max lines to scan
			set minLoopsBeforeAssumeEndOfDoc to 5
			set lineCount to 0

			repeat while (not insertionFound) and (lineCount < safetyLimit)
				-- Select current line content
				key code 124 using {command down} -- end of line
				delay 0.05
				key code 123 using {command down, shift down} -- Shift+Cmd+Left = select to start of line
				delay 0.05
				keystroke "c" using command down
				delay 0.15
				set lineContent to (the clipboard as text)

				-- trim whitespace
				repeat until last character of lineContent is not " "
					set lineContent to (characters 1 thru -2 of lineContent) as string
				end repeat

				log "lineContent: " & lineContent
				log "length of lineContent: " & length of lineContent
				set isDateLine to false
				if length of lineContent = 10 then
					set firstFour to text 1 thru 4 of lineContent
					set char5 to character 5 of lineContent
					set char8 to character 8 of lineContent
					log "firstFour: " & firstFour
					log "char5: " & char5
					log "char8: " & char8
					if char5 = "-" and char8 = "-" then
						set isDateLine to true
					end if
				end if
				log "isDateLine: " & isDateLine

				if isDateLine then
					-- We found the next date section. Insert BEFORE this line.
					-- Move cursor to very start of this line
					key code 123 using {command down} -- start of line
					delay 0.1
					-- Insert our entry and a newline ABOVE (by typing then moving up isn't clean;
					-- instead type entry + newline, which pushes this date down)
					keystroke entryText
					keystroke "b" using {command down, shift down} -- force to plain text
					log "set formatting to body"
					key code 36 -- Return
					delay 0.1
					-- Cursor is now on the (pushed-down) date line. Done.
					keystroke "j" using {command down, shift down} -- set to subheader
					log "set formatting to subheader"
					set insertionFound to true
				else

					-- Check if we're at the end of the document
					-- Try moving down; if clipboard doesn't change and we're stuck, we're at end
					key code 123 using {command down} -- start of line
					delay 0.05

					-- Try to move down one line
					key code 125 -- Down
					delay 0.05
					key code 123 using {command down} -- start of line (in case we wrapped)
					delay 0.05

					-- Select line again to check if we moved or if doc ended
					key code 124 using {command down}
					delay 0.05
					key code 123 using {command down, shift down}
					delay 0.05
					keystroke "c" using command down
					delay 0.15
					set nextLineContent to (the clipboard as text)

					log "nextLineContent: " & nextLineContent
					log "lineContent: " & lineContent
					log "lineCount: " & lineCount
					log "insertionFound: " & insertionFound
					if nextLineContent = lineContent and lineCount > minLoopsBeforeAssumeEndOfDoc then
						log "stuck at end of document"
						-- Likely stuck at end of document; insert here at end
						key code 124 using {command down} -- end of line
						delay 0.1
						key code 36 -- Return (new line)
						keystroke entryText
						keystroke "b" using {command down, shift down} -- force to plain text
						log "set formatting to body"
						set insertionFound to true
					end if

					set lineCount to lineCount + 1
				end if -- if !isDateLine (else block of "if isDateLine")
			end repeat

			-- Fallback if loop exhausted
			if not insertionFound then
				log "loop exhausted"
				key code 124 using {command down}
				delay 0.1
				key code 36
				keystroke entryText
				keystroke "b" using {command down, shift down} -- force to plain text
				log "set formatting to body"
			end if

		else
			log "date does not exist"
			-- -------------------------------------------------------
			-- DATE DOES NOT EXIST: find insertion point for new date heading.
			-- Insert after any existing content before the first date section.
			-- Strategy: Find the first existing date line (search for "-" pattern).
			-- -------------------------------------------------------

			-- Go to top of document first
			key code 126 using {command down} -- Cmd+Up = top of doc
			log "cursor at top of doc"
			delay 0.2
			-- Skip the title line (first line)
			key code 125 -- Down
			log "cursor one line down"
			delay 0.1
			key code 123 using {command down} -- start of line
			log "cursor at start of line"
			delay 0.1

			set firstDateFound to false
			set safetyLimit to 500
			set minLoopsBeforeAssumeEndOfDoc to 5
			set lineCount to 0

			repeat while (not firstDateFound) and (lineCount < safetyLimit)
				key code 124 using {command down}
				log "did code 124"
				delay 0.05
				key code 123 using {command down, shift down}
				log "did code 123"
				delay 0.05
				keystroke "c" using command down
				log "copied"
				delay 0.15
				set lineContent to (the clipboard as text)

				-- trim whitespace
				repeat until lineContent is "" or last character of lineContent is not " "
					set lineContent to (characters 1 thru -2 of lineContent) as string
				end repeat

				log "lineContent: " & lineContent
				log "length of lineContent: " & length of lineContent
				set isDateLine to false
				if length of lineContent = 10 then
					set firstFour to text 1 thru 4 of lineContent
					set char5 to character 5 of lineContent
					set char8 to character 8 of lineContent
					log "firstFour: " & firstFour
					log "char5: " & char5
					log "char8: " & char8
					if char5 = "-" and char8 = "-" then
						set isDateLine to true
					end if
				end if
				log "isDateLine: " & isDateLine

				if isDateLine then
					-- Insert today's date + entry BEFORE this line
					key code 123 using {command down}
					delay 0.1
					keystroke dateString
					keystroke "j" using {command down, shift down} -- set to subheader
					log "set formatting to subheader"
					key code 36
					keystroke entryText
					keystroke "b" using {command down, shift down} -- force to plain text
					log "set formatting to body"
					key code 36
					keystroke "j" using {command down, shift down} -- set to subheader
					log "set formatting to subheader"
					delay 0.1
					set firstDateFound to true
				else
					-- Check for end of document
					key code 123 using {command down}
					delay 0.05
					key code 125
					delay 0.05
					key code 123 using {command down}
					delay 0.05
					key code 124 using {command down}
					delay 0.05
					key code 123 using {command down, shift down}
					delay 0.05
					keystroke "c" using command down
					delay 0.15
					set nextLineContent to (the clipboard as text)

					log "nextLineContent: " & nextLineContent
					log "lineContent: " & lineContent
					log "lineCount: " & lineCount
					log "firstDateFound: " & firstDateFound
					if nextLineContent = lineContent and lineCount > minLoopsBeforeAssumeEndOfDoc then
						log "end of doc"
						-- End of doc, no prior date found Ñ append at end
						key code 124 using {command down}
						delay 0.1
						key code 36
						keystroke dateString
						keystroke "j" using {command down, shift down} -- set to subheader
						log "set formatting to subheader"
						key code 36
						keystroke entryText
						keystroke "b" using {command down, shift down} -- force to plain text
						log "set formatting to body"
						set firstDateFound to true
					end if

					set lineCount to lineCount + 1
				end if
			end repeat

		end if

	end tell
end tell
end run


-- Helper: close Find bar if open
on closeFindBar()
	log "closing find bar if open"
	tell application "System Events"
		tell process "Notes"
			key code 53 -- Escape
		end tell
	end tell
	delay 0.2
end closeFindBar


