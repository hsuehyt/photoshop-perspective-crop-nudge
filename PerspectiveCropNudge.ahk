; Perspective Crop: select ONE corner and move it with the arrow keys
; (Photoshop on Windows, AutoHotkey v2)
;
; 1. Draw the perspective crop grid as usual.
; 2. Press F10 (or Ctrl+Alt+X). W, H and Resolution are filled in (see Settings),
;    and the top-left corner is selected for you,
;    and an orange frame shows which corner is selected.
; 3. Arrow keys         = move only that corner 1 screen pixel
;                         (zoomed in past 100%: 1 image pixel)
;    Shift + any arrow  = switch between 1-pixel and 10-pixel moves
;                         (this press only switches, it does not move the corner)
; 4. Tab                = next corner (clockwise)
;    Shift + Tab        = previous corner
;    You can also click a corner to select it.
; 5. F10, Enter (apply) or Esc (cancel) returns to normal.
;
; Only corners that are visible on screen can be selected.

#Requires AutoHotkey v2.0
#SingleInstance Force

; ---- Settings ----
global SmallStep := 1
global BigStep   := 10
global DragDelay := 15   ; ms between mouse steps; raise to 30-40 if moves are missed
global SettleDelay := 50 ; ms to wait at the final position before letting go
global HoldTime := 1000  ; ms to keep holding the corner after the last arrow press
global FollowZoom := true ; zoomed in past 100%, move by image pixels, not screen pixels
global RingColor := "FF8800" ; color of the frame around the selected corner

; Typed into the options bar when F10 turns corner mode on.
; Leave a value empty ("") to skip that field.
global AutoFill := false  ; true = fill in the three values below
global CropWidth := "1200 px"
global CropHeight := "1200 px"
global CropResolution := "72"   ; in the unit shown next to the field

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
global HandleSize := 0     ; width of a corner square; 0 = corners not found yet
global CornerIndex := 1    ; position of the selected corner, clockwise
global CornerCount := 0    ; how many corners were visible
global Ring := 0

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
Tab::NextCorner(1)
+Tab::NextCorner(-1)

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
    ShowStatus(CornerName() " selected - arrows move it " Step unit " (Tab = next, Shift+arrow = 1/10, F10 = off)")
}

CornerName() {
    if CornerCount = 4
        return ["Top-left", "Top-right", "Bottom-right", "Bottom-left"][CornerIndex] " corner"
    if CornerCount > 0
        return "Corner " CornerIndex " of " CornerCount " visible"
    return "Corner"
}

; Read the zoom from Photoshop's title bar, such as "photo.jpg @ 200% (RGB/8*)".
; Returns 2 for 200%, or 0 if the title does not show it.
GetZoom() {
    try {
        if RegExMatch(WinGetTitle("A") " " WinGetTitle(PhotoshopWindow()), ".*@\s*(\d+(?:[.,]\d+)?)\s*%", &m)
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
    Critical
    LetGo()
    global WorkedOnce := true
    global CornerMode := on
    global HasCorner := false
    global Step := SmallStep
    if on {
        SetTimer CheckActive, 300
        filled := FillCropSize()
        corners := FindCorners()
        loop filled ? 8 : 0 {      ; a large image can take a moment to redraw
            if corners.Length = 4
                break
            Sleep 100
            corners := FindCorners()
        }
        if corners.Length {
            PickCorner(corners, 1)
            if filled
                ClickCorner()   ; take the keyboard focus out of the options bar
            else if AutoFill
                ShowStatus(CornerName() " selected - W/H/Resolution not found, so not filled in (F10 = off)")
        } else
            ShowStatus("No corners found - draw the crop, then press Tab or click a corner (F10 = off)")
    } else {
        SetTimer CheckActive, 0
        HideRing()
        ToolTip
    }
}

; The big Photoshop window. While a field in the options bar has the focus,
; the active window can be just the options bar, so look for the big one.
PhotoshopWindow() {
    active := WinExist("A")
    try {
        WinGetPos , , &w, &h, active
        if w >= 400 && h >= 300
            return active
    }
    best := active, bestArea := 0
    for hwnd in WinGetList("ahk_exe Photoshop.exe") {
        try {
            if WinGetMinMax(hwnd) = -1
                continue
            WinGetPos , , &w, &h, hwnd
            if w * h > bestArea
                best := hwnd, bestArea := w * h
        }
    }
    return best
}

ShowStatus(text) {
    UsePhysicalPixels()
    WinGetPos &wx, &wy, &ww, , PhotoshopWindow()
    ToolTip text, wx + ww // 2 - 150, wy + 8
}

; Switch off automatically when you leave Photoshop.
CheckActive() {
    Critical
    if !WinActive("ahk_exe Photoshop.exe") {
        SetMode(false)
        return
    }
    ; Scrolled or zoomed: do not leave the frame in the wrong place.
    if HasCorner && !Holding && CornerCount && !GetKeyState("LButton", "P") {
        UsePhysicalPixels()
        if FindNear(CornerX, CornerY, &x, &y)
            ShowRing()
        else
            HideRing()
    }
}

; ---- Filling in W, H and Resolution ----
; Finds the "swap" icon and the letter H between the W and H fields.
; Only the Perspective Crop Tool has them side by side.
OptionsBarPicture() {
    static bmp := 0
    if bmp
        return bmp
    ; Gray levels, one digit per pixel, one line per row.
    rows := StrSplit("
    (LTrim
        55555555555555555555555555555555555555555555555555555
        55555555555555555655555555555555555555555555555555555
        55555555555555556e85555555555555555555555555555555555
        55555555555555556ee8555555555555555555555555555555555
        5555555555699999aeee855555555555555555555555555555555
        55555555558eeeeeeeeed55555555555555555555ca5555ab5555
        55555555555777778eee755555555555555555555ca5555ab5555
        55555555875555556ee7555555555555555555555ca5555ab5555
        55555558e85555556e75555555555555555555555ca5555ab5555
        5555558ee85555555655555555555555555555555ceeeeeeb5555
        555558eeeeeeeeea5555555555555555555555555ca5555ab5555
        555558eeeeeeeeea5555555555555555555555555ca5555ab5555
        5555558ee85555555555555555555555555555555ca5555ab5555
        55555558e85555555555555555555555555555555ca5555ab5555
        55555555885555555555555555555555555555555ca5555ab5555
        55555555555555555555555555555555555555555555555555555
        55555555555555555555555555555555555555555555555555555
        55555555555555555555555555555555555555555555555555555
        55555555555555555555555555555555555555555555555555555
    )", "`n", "`r")
    w := StrLen(rows[1]), h := rows.Length
    screen := DllCall("GetDC", "Ptr", 0, "Ptr")
    dc := DllCall("CreateCompatibleDC", "Ptr", screen, "Ptr")
    bmp := DllCall("CreateCompatibleBitmap", "Ptr", screen, "Int", w, "Int", h, "Ptr")
    old := DllCall("SelectObject", "Ptr", dc, "Ptr", bmp, "Ptr")
    for y, row in rows
        loop parse row
            DllCall("SetPixelV", "Ptr", dc, "Int", A_Index - 1, "Int", y - 1, "UInt", Integer("0x" A_LoopField) * 0x111111)
    DllCall("SelectObject", "Ptr", dc, "Ptr", old)
    DllCall("DeleteDC", "Ptr", dc)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", screen)
    return bmp
}

FillCropSize() {
    if !AutoFill
        return false
    UsePhysicalPixels()
    CoordMode "Pixel", "Screen"
    WinGetPos &wx, &wy, &ww, , PhotoshopWindow()
    try {
        if !ImageSearch(&fx, &fy, wx, wy, wx + ww - 1, wy + 160, "*75 HBITMAP:*" OptionsBarPicture())
            return false
    } catch
        return false
    KeyWait "Ctrl"
    KeyWait "Alt"

    pt := Buffer(8, 0)
    DllCall("GetCursorPos", "Ptr", pt)
    BlockInput "MouseMove"
    for field in [[-66, CropWidth], [114, CropHeight], [342, CropResolution]] {
        if field[2] = ""
            continue
        MoveTo(fx + field[1], fy + 9)
        Sleep DragDelay
        Click
        Sleep 60
        Send "^a"
        Sleep 30
        SendText field[2]   ; not affected by a Chinese input method
        Sleep 30
        Send "{Tab}"        ; confirms the value (Enter could apply the crop)
        Sleep 60
    }
    MoveTo(NumGet(pt, 0, "Int"), NumGet(pt, 4, "Int"))
    BlockInput "MouseMoveOff"
    return true
}

; A click without a drag does not move the corner.
ClickCorner() {
    pt := Buffer(8, 0)
    DllCall("GetCursorPos", "Ptr", pt)
    MoveTo(CornerX, CornerY)
    Sleep DragDelay
    Click
    Sleep DragDelay * 2
    MoveTo(NumGet(pt, 0, "Int"), NumGet(pt, 4, "Int"))
}

; ---- Finding the corners ----
; Photoshop draws each corner as a white square with a blue edge.
; Make the same picture in memory, then search the screen for it.
HandlePicture(size) {
    static made := Map()
    if made.Has(size)
        return made[size]
    screen := DllCall("GetDC", "Ptr", 0, "Ptr")
    dc := DllCall("CreateCompatibleDC", "Ptr", screen, "Ptr")
    bmp := DllCall("CreateCompatibleBitmap", "Ptr", screen, "Int", size, "Int", size, "Ptr")
    old := DllCall("SelectObject", "Ptr", dc, "Ptr", bmp, "Ptr")
    edge := size >= 19 ? 2 : 1
    for part in [[0, 0xF08E55], [edge, 0xF4F4F4]] {   ; colors are BGR
        rect := Buffer(16)
        NumPut("Int", part[1], "Int", part[1], "Int", size - part[1], "Int", size - part[1], rect)
        brush := DllCall("CreateSolidBrush", "UInt", part[2], "Ptr")
        DllCall("FillRect", "Ptr", dc, "Ptr", rect, "Ptr", brush)
        DllCall("DeleteObject", "Ptr", brush)
    }
    DllCall("SelectObject", "Ptr", dc, "Ptr", old)
    DllCall("DeleteDC", "Ptr", dc)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", screen)
    return made[size] := bmp
}

; Is there a corner square inside this area? Gives its center.
FindSquare(size, x1, y1, x2, y2, &cx, &cy) {
    CoordMode "Pixel", "Screen"
    if x2 - x1 + 1 < size || y2 - y1 + 1 < size
        return false
    try {
        if ImageSearch(&fx, &fy, x1, y1, x2, y2, "*12 HBITMAP:*" HandlePicture(size)) {
            cx := fx + size // 2
            cy := fy + size // 2
            return true
        }
    }
    return false
}

; All visible corners, clockwise from the top left.
FindCorners() {
    global HandleSize
    UsePhysicalPixels()
    WinGetPos &wx, &wy, &ww, &wh, PhotoshopWindow()
    sizes := [11, 9, 13, 15, 17, 19, 21, 22, 23]   ; depends on display scaling
    if HandleSize
        sizes.InsertAt(1, HandleSize)
    for size in sizes {
        found := []
        top := wy
        while found.Length < 4 && FindSquare(size, wx, top, wx + ww - 1, wy + wh - 1, &cx, &cy) {
            found.Push([cx, cy])
            ; Others at exactly the same height, further right.
            row := cy - size // 2
            while found.Length < 4 && FindSquare(size, cx + 1, row, wx + ww - 1, row + size - 1, &cx, &cy)
                found.Push([cx, cy])
            top := row + 1
        }
        if found.Length {
            HandleSize := size
            return SortClockwise(found)
        }
    }
    return []
}

SortClockwise(points) {
    mx := 0, my := 0
    for p in points
        mx += p[1] / points.Length, my += p[2] / points.Length
    for p in points
        p.Push(DllCall("msvcrt\atan2", "Double", p[2] - my, "Double", p[1] - mx, "CDecl Double"))
    sorted := []
    for p in points {
        at := 1
        while at <= sorted.Length && sorted[at][3] <= p[3]
            at++
        sorted.InsertAt(at, p)
    }
    return sorted
}

; Look for a corner close to a known position.
FindNear(x, y, &cx, &cy) {
    if !HandleSize
        return false
    reach := HandleSize // 2 + 8
    x := Round(x), y := Round(y)
    return FindSquare(HandleSize, x - reach, y - reach, x + reach, y + reach, &cx, &cy)
}

PickCorner(corners, index) {
    global CornerX, CornerY, CornerIndex, CornerCount, HasCorner, SelectedZoom
    CornerIndex := index
    CornerCount := corners.Length
    CornerX := corners[index][1]
    CornerY := corners[index][2]
    HasCorner := true
    SelectedZoom := GetZoom()
    ShowRing()
    ShowStep()
}

; Tab: go to the next corner. Shift+Tab: the previous one.
NextCorner(direction) {
    Critical
    LetGo()
    corners := FindCorners()
    if !corners.Length {
        LoseCorner("No corners visible - draw the crop or scroll to a corner (F10 = off)")
        return
    }
    current := 0
    if HasCorner {
        for i, p in corners
            if Abs(p[1] - CornerX) <= 8 && Abs(p[2] - CornerY) <= 8
                current := i
        if !current && corners.Length = CornerCount
            current := CornerIndex       ; same corners after a scroll or zoom
    }
    if !current
        next := direction > 0 ? 1 : corners.Length
    else
        next := Mod(current - 1 + direction + corners.Length, corners.Length) + 1
    PickCorner(corners, next)
}

LoseCorner(text) {
    global HasCorner := false
    global CornerCount := 0
    HideRing()
    ShowStatus(text)
}

; Before grabbing: make sure that the corner is really there.
; Returns true when it is safe to move it.
CheckCorner() {
    global CornerX, CornerY, SelectedZoom
    if FindNear(CornerX, CornerY, &x, &y) {
        if Abs(x - CornerX) > 1 || Abs(y - CornerY) > 1 {
            CornerX := x
            CornerY := y
        }
        SelectedZoom := GetZoom()
        return true
    }
    ; Scrolled or zoomed. With all four visible, it is clear which one it was.
    corners := FindCorners()
    if corners.Length = 4 && CornerCount = 4 {
        PickCorner(corners, CornerIndex)
        return true
    }
    if corners.Length {
        PickCorner(corners, 1)
        ShowStatus("The view changed - " CornerName() " is selected. Press an arrow to move it, or Tab for the next")
    } else
        LoseCorner("No corners visible - scroll to a corner and press Tab (F10 = off)")
    return false
}

; ---- Frame around the selected corner ----
ShowRing() {
    global Ring
    UsePhysicalPixels()
    inner := HandleSize ? HandleSize + 10 : 21
    outer := inner + 6
    if !Ring {
        ; Clicks go through it, and it never takes the focus.
        Ring := Gui("-Caption +AlwaysOnTop +ToolWindow -DPIScale +E0x20 +E0x80000 +E0x8000000")
        Ring.BackColor := RingColor
        WinSetTransparent 255, Ring
    }
    a := 3, b := outer - 3
    Ring.Show("NA x" Round(CornerX) - outer // 2 " y" Round(CornerY) - outer // 2 " w" outer " h" outer)
    WinSetRegion "0-0 " outer "-0 " outer "-" outer " 0-" outer " 0-0 " a "-" a " " b "-" a " " b "-" b " " a "-" b " " a "-" a, Ring
}

HideRing() {
    if Ring   ; moved away, because hiding a window can disturb the keyboard focus
        Ring.Show("NA x-32000 y-32000")
}

; A click selects the corner under the mouse.
SelectCorner() {
    global CornerX, CornerY, HasCorner, SelectedZoom, CornerCount, CornerIndex
    UsePhysicalPixels()
    pt := Buffer(8, 0)
    DllCall("GetCursorPos", "Ptr", pt)
    x := NumGet(pt, 0, "Int")
    y := NumGet(pt, 4, "Int")

    ; A click in the menu or options bar (such as the tick) ends corner mode.
    WinGetPos , &wy, , , PhotoshopWindow()
    if y < wy + 58 * A_ScreenDPI / 96 {
        SetMode(false)
        return
    }
    Sleep 60   ; let Photoshop redraw
    Critical
    corners := FindCorners()
    if corners.Length {
        for i, p in corners {
            if Abs(p[1] - x) <= HandleSize + 4 && Abs(p[2] - y) <= HandleSize + 4 {
                PickCorner(corners, i)
                return
            }
        }
        ; Clicked somewhere else: keep the same corner selected.
        PickCorner(corners, (HasCorner && corners.Length = CornerCount) ? CornerIndex : 1)
        return
    }
    if HandleSize {
        LoseCorner("No corners visible - draw the crop, then press Tab (F10 = off)")
        return
    }
    ; The squares were never recognized on this screen: trust the click.
    CornerX := x
    CornerY := y
    CornerIndex := 1
    CornerCount := 0
    HasCorner := true
    SelectedZoom := GetZoom()
    ShowRing()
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

    if !Holding {
        if CornerCount {
            if !CheckCorner()
                return
        } else {
            ; Selected by click only: after zooming, it is somewhere else.
            zoom := GetZoom()
            if zoom && SelectedZoom && zoom != SelectedZoom {
                LoseCorner("Zoom changed - click the corner again (F10 = off)")
                return
            }
        }
    }
    zoom := GetZoom()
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
    ShowRing()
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
