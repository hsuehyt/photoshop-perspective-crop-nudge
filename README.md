# photoshop-perspective-crop-nudge

Move **one corner** of Photoshop's **Perspective Crop Tool** with the arrow keys on Windows.

In Photoshop, the arrow keys move all four corners of a perspective crop together. With this small [AutoHotkey](https://www.autohotkey.com) script, you click a corner to select it, and the arrow keys then move only that corner.

---

## Requirements

- Windows
- Adobe Photoshop
- [AutoHotkey v2](https://www.autohotkey.com)

## Files

| File | What it does |
|---|---|
| `PerspectiveCropNudge.ahk` | The script |
| `StartCornerNudge.jsx` | Optional. Starts the script when Photoshop opens |

## Install

1. Install AutoHotkey v2.
2. Download this repo (**Code > Download ZIP**) and unzip it into a folder you won't move, such as `C:\Tools\Photoshop`.
3. Double-click `PerspectiveCropNudge.ahk`. A green **H** icon appears in the system tray.

## Use

1. In Photoshop, turn off **View > Snap**, so corners don't jump to edges and guides.
2. Draw a perspective crop.
3. Press **F10**. A message appears at the top of the window.
4. Click a corner handle to select it.
5. Press the arrow keys to move that corner.
6. Click another corner to switch to it, or press **Enter** to apply the crop.

| Key | Action |
|---|---|
| **F10** or **Ctrl + Alt + X** | Turn corner mode on or off |
| **Click a corner** | Select it |
| **Arrow keys** | Move the selected corner |
| **Shift + any arrow** | Switch between 1-pixel and 10-pixel steps |
| **Enter** / **Esc** | Apply / cancel the crop, and leave corner mode |

At 100% zoom or below, a step is 1 screen pixel. Zoomed in past 100%, it is 1 image pixel.

## Start it with Photoshop

1. Keep `StartCornerNudge.jsx` and `PerspectiveCropNudge.ahk` in the same folder.
2. In Photoshop, open **File > Scripts > Script Events Manager**.
3. Tick **Enable Events to Run Scripts/Actions**.
4. Set **Photoshop Event** to **Start Application**.
5. Select **Script**, choose **Browse...** and pick `StartCornerNudge.jsx`.
6. Click **Add**, then **Done**, and restart Photoshop.

The script closes by itself a few seconds after Photoshop closes.

## Settings

Open `PerspectiveCropNudge.ahk` in a text editor and change the values near the top. Then run the script again.

| Setting | Default | Meaning |
|---|---|---|
| `SmallStep` | `1` | Normal step |
| `BigStep` | `10` | Step after Shift + arrow |
| `DragDelay` | `15` | Milliseconds between mouse steps. Try 30-40 if moves are missed |
| `SettleDelay` | `50` | Milliseconds to wait before letting go of the corner. Try 100 if a corner jumps |
| `HoldTime` | `1000` | Milliseconds to keep holding the corner after the last arrow press |
| `FollowZoom` | `true` | Past 100% zoom, move by image pixels. `false` always uses screen pixels |

## How it works

Photoshop scripts can't run while a crop is active, so the script drags the corner with the mouse for you. The first arrow press grabs the corner, and further presses move it directly. It lets go about a second after the last press.

This explains a few things you may notice:

- **The pointer jumps to the corner and freezes while the corner is held.** Click to release it early.
- **The first small move springs slightly.** Photoshop ignores a 1-pixel drag, so the first move goes a few pixels past the target and steps back.
- **One undo may take back several arrow presses.**

## Troubleshooting

- **Nothing happens on F10.** Check for the green **H** icon in the system tray. Try **Fn + F10** or **Ctrl + Alt + X**. If Photoshop runs as administrator, the script must too.
- **The wrong thing moves after scrolling or zooming.** Click the corner again. The script remembers a screen position, and it can detect a zoom but not a scroll.
- **The corner jumps several pixels.** Turn off **View > Snap**, then try a higher `SettleDelay`.
- **Antivirus quarantines the script.** Norton has flagged it as `IDP.Generic`, probably because it listens for keys and controls the mouse. The script is plain text, so you can read it before deciding. If you allow it, make an exception for this one file, not for AutoHotkey or a whole folder.

## License

[MIT](LICENSE)

This project is not affiliated with or endorsed by Adobe or AutoHotkey.
