; Perspective Crop: select ONE corner and move it with the arrow keys
; (Photoshop on Windows, AutoHotkey v2)
;
; 1. Draw the perspective crop grid as usual.
; 2. Press F10 (or Ctrl+Alt+X) once to switch from "arrows move all four corners"
;    to "arrows move the selected corner".
; 3. Click a corner handle to select it (dragging it also selects it).
; 4. Arrow keys       = move only that corner 1 screen pixel
;                        (zoomed in past 100%: 1 image pixel)
;    Shift + any arrow = switch between 1-pixel and 10-pixel moves
;                        (this press only switches, it does not move the corner)
; 5. Click another corner to select that one instead.
; 6. F10, Enter (apply) or Esc (cancel) returns to normal.
;
; After zooming or scrolling the image, click the corner again.

#Requires AutoHotkey v2.0
#SingleInstance Force

; ---- Settings ----
global SmallStep := 1
global BigStep   := 10
global DragDelay := 15   ; ms between mouse steps; raise to 30-40 if moves are missed
global SettleDelay := 50 ; ms to wait at the final position before letting go
global HoldTime := 1000  ; ms to keep holding the corner after the last arrow press
global FollowZoom := true ; zoomed in past 100%, move by image pixels, not screen pixels
; The on/off keys are the "F10::" and "^!x::" (Ctrl+Alt+X) lines below.
; ------------------

global CornerMode := false
global HasCorner := false
global CornerX := 0
global CornerY := 0
global WorkedOnce := false
global Step := SmallStep
global Holding := false
global SelectedZoom := 0

SendMode "Event"
SetMouseDelay -1
SetKeyDelay -1
CoordMode "ToolTip", "Screen"

TrayTip "Press F10 during a perspective crop.", "Corner nudge is running"

; Close this script when Photoshop closes.
global SeenPhotoshop := false
SetTimer WatchPhotoshop, 3000
OnExit((*) => LetGo())

#HotIf WinActive("ahk_exe Photoshop.exe")
F10::SetMode(!CornerMode)
^!x::SetMode(!CornerMode)

; Until it has worked once in Photoshop, F10 elsewhere shows a test message.
#HotIf !WorkedOnce && !WinActive("ahk_exe Photoshop.exe")
~F10::TestMessage()
~^!x::TestMessage()

; While the script is holding a corner: let go first, then do the key.
#HotIf Holding
*LButton::LetGo()
$Enter::LetGoThen("{Enter}")
$NumpadEnter::LetGoThen("{NumpadEnter}")
$Esc::LetGoThen("{Esc}")

#HotIf CornerMode && WinActive("ahk_exe Photoshop.exe")
~LButton Up::SelectCorner()
~+LButton Up::SelectCorner()
~Enter::SetMode(false)
~NumpadEnter::SetMode(false)
~Esc::SetMode(false)

#HotIf CornerMode && HasCorner && WinActive("ahk_exe Photoshop.exe")
Up::Nudge(0, -Step)
Down::Nudge(0, Step)
Left::Nudge(-Step, 0)
Right::Nudge(Step, 0)
+Up::ToggleStep("Up")
+Down::ToggleStep("Down")
+Left::ToggleStep("Left")
+Right::ToggleStep("Right")
#HotIf

; Shift + arrow switches the step size: 1 px <-> 10 px.
ToggleStep(key) {
    LetGo()
    Critical "Off"
    global Step := (Step = SmallStep) ? BigStep : SmallStep
    ShowStep()
    KeyWait key   ; holding the key down switches only once
}

ShowStep() {
    unit := (FollowZoom && SelectedZoom > 1) ? " image px" : " screen px"
    ShowStatus("Corner selected - arrows move it " Step unit " (Shift+arrow = switch, F10 = off)")
}

; Read the zoom from Photoshop's title bar, such as "photo.jpg @ 200% (RGB/8*)".
; Returns 2 for 200%, or 0 if the title does not show it.
GetZoom() {
    try {
        if RegExMatch(WinGetTitle("A"), ".*@\s*(\d+(?:[.,]\d+)?)\s*%", &m)
            return Number(StrReplace(m[1], ",", ".")) / 100
    }
    return 0
}

WatchPhotoshop() {
    global SeenPhotoshop
    if ProcessExist("Photoshop.exe")
        SeenPhotoshop := true
    else if SeenPhotoshop
        ExitApp
}

TestMessage() {
    try name := WinGetProcessName("A")
    catch
        name := "unknown"
    ToolTip "The key works. Active program: " name " (not Photoshop.exe)"
    SetTimer () => ToolTip(), -4000
}

SetMode(on) {
    LetGo()
    global WorkedOnce := true
    global CornerMode := on
    global HasCorner := false
    global Step := SmallStep
    if on {
        ShowStatus("Click a corner to select it (F10 = off)")
        SetTimer CheckActive, 300
    } else {
        SetTimer CheckActive, 0
        ToolTip
    }
}

ShowStatus(text) {
    UsePhysicalPixels()
    WinGetPos &wx, &wy, &ww, , "A"
    ToolTip text, wx + ww // 2 - 150, wy + 8
}

; Switch off automatically when you leave Photoshop.
CheckActive() {
    if !WinActive("ahk_exe Photoshop.exe")
        SetMode(false)
}

; Remember where you clicked: that is the selected corner.
SelectCorner() {
    global CornerX, CornerY, HasCorner, SelectedZoom
    UsePhysicalPixels()
    pt := Buffer(8, 0)
    DllCall("GetCursorPos", "Ptr", pt)
    x := NumGet(pt, 0, "Int")
    y := NumGet(pt, 4, "Int")

    ; A click in the menu or options bar (such as the tick) ends corner mode.
    WinGetPos , &wy, , , "A"
    if y < wy + 58 * A_ScreenDPI / 96 {
        SetMode(false)
        return
    }
    CornerX := x
    CornerY := y
    HasCorner := true
    SelectedZoom := GetZoom()
    ShowStep()
}

; Move the selected corner by exactly dx, dy pixels.
; The first press grabs the corner. Further presses move it directly.
Nudge(dx, dy) {
    global CornerX, CornerY, Holding, HasCorner
    Critical
    if GetKeyState("LButton", "P")   ; you are dragging by hand
        return
    UsePhysicalPixels()

    ; After zooming, the corner is somewhere else on screen.
    zoom := GetZoom()
    if zoom && SelectedZoom && zoom != SelectedZoom {
        LetGo()
        HasCorner := false
        ShowStatus("Zoom changed - click the corner again (F10 = off)")
        return
    }
    if FollowZoom && zoom > 1 {
        dx *= zoom
        dy *= zoom
    }
    targetX := CornerX + dx
    targetY := CornerY + dy

    if !Holding {
        Holding := true
        BlockInput "MouseMove"       ; a bumped mouse must not drag the corner
        MoveTo(CornerX, CornerY)
        Sleep DragDelay
        Click "Down"
        Sleep DragDelay

        ; Photoshop ignores a drag that is too small, so the first move
        ; goes slightly past the target and steps back.
        if Max(Abs(dx), Abs(dy)) < 5 {
            dirX := dx = 0 ? 0 : (dx > 0 ? 1 : -1)
            dirY := dy = 0 ? 0 : (dy > 0 ? 1 : -1)
            for extra in [4, 2, 1] {
                MoveTo(targetX + dirX * extra, targetY + dirY * extra)
                Sleep DragDelay
            }
        }
    }
    MoveTo(targetX, targetY)
    CornerX := targetX
    CornerY := targetY
    Sleep DragDelay
    SetTimer LetGoWhenIdle, -HoldTime
}

LetGoWhenIdle() {
    for key in ["Up", "Down", "Left", "Right"] {
        if GetKeyState(key, "P") {   ; still pressing an arrow
            SetTimer LetGoWhenIdle, -HoldTime
            return
        }
    }
    LetGo()
}

; Release the corner at its current position.
LetGo() {
    global Holding
    Critical
    if !Holding
        return
    SetTimer LetGoWhenIdle, 0
    UsePhysicalPixels()

    ; Shift would constrain the drag, so lift it for a moment.
    shiftHeld := GetKeyState("Shift", "P")
    if shiftHeld
        Send "{Blind}{Shift up}"
    MoveTo(CornerX, CornerY)
    Sleep SettleDelay
    Click "Up"
    Sleep DragDelay * 2
    BlockInput "MouseMoveOff"
    Holding := false
    if shiftHeld && GetKeyState("Shift", "P")
        Send "{Blind}{Shift down}"
}

LetGoThen(keys) {
    LetGo()
    Send keys
    SetMode(false)
}

MoveTo(x, y) {
    DllCall("SetCursorPos", "Int", Round(x), "Int", Round(y))
}

; Use true screen pixels, even with display scaling.
UsePhysicalPixels() {
    DllCall("SetThreadDpiAwarenessContext", "Ptr", -4, "Ptr")
}
