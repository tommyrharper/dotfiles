-- Adds each app path in argv to Login Items unless already there.
on run argv
  tell application "System Events"
    set existing to path of every login item
    repeat with p in argv
      if existing does not contain (p as text) then make login item at end with properties {path:(p as text), hidden:false}
    end repeat
  end tell
  return
end run
