# photoshop-perspective-crop-nudge

Move **one corner** of Photoshop's **Perspective Crop Tool** with the arrow keys on Windows.

In Photoshop, the arrow keys move all four corners of a perspective crop together. With this small [AutoHotkey](https://www.autohotkey.com) script, the arrow keys move only the selected corner, and **Tab** goes to the next one.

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
3. Press **F10**. The top-left corner is selected, with an orange frame around it.
4. Press the arrow keys to move that corner.
5. Press **Tab** for the next corner, clockwise.
6. Press **Enter** to apply the crop.

| Key | Action |
|---|---|
| **F10** or **Ctrl + Alt + X** | Turn corner mode on or off |
| **Arrow keys** | Move the selected corner |
| **Tab** / **Shift + Tab** | Next / previous corner |
| **Click a corner** | Select it |
| **Shift + any arrow** | Switch between 1-pixel and 10-pixel steps |
| **Enter** / **Esc** | Apply / cancel the crop, and leave corner mode |

At 100% zoom or below, a step is 1 screen pixel. Zoomed in past 100%, it is 1 image pixel.

Only corners that are visible on screen can be selected. While corner mode is on, Tab does not hide Photoshop's panels.

## Fill in the crop size automatically

F10 can also type W, H and Resolution into the options bar for you. This is off by default, because it replaces the values that are there. To turn it on, open `PerspectiveCropNudge.ahk` in a text editor and change these lines:

```
global AutoFill := true
global CropWidth := "1200 px"
global CropHeight := "1200 px"
global CropResolution := "72"
```

- Leave a value empty (`""`) to skip that field.
- The script doesn't change the resolution unit, so check that it is the one you want, such as **Pixels/in**.
- If the crop area doesn't have the same proportions as W and H, the result is stretched.
- Don't type while the values are being filled in. It takes about a second.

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
| `RingColor` | `"FF8800"` | Color of the frame around the selected corner |
| `AutoFill` | `false` | Fill in W, H and Resolution on F10 |
| `CropWidth`, `CropHeight`, `CropResolution` | `"1200 px"`, `"1200 px"`, `"72"` | The values to fill in |
| `FollowZoom` | `true` | Past 100% zoom, move by image pixels. `false` always uses screen pixels |

## How it works

Photoshop scripts can't run while a crop is active, so the script finds the corner squares by looking for them on screen, then drags the selected one with the mouse for you. The first arrow press grabs the corner, and further presses move it directly. It lets go about a second after the last press.

This explains a few things you may notice:

- **The pointer jumps to the corner and freezes while the corner is held.** Click to release it early.
- **The first small move springs slightly.** Photoshop ignores a 1-pixel drag, so the first move goes a few pixels past the target and steps back.
- **One undo may take back several arrow presses.**

## Troubleshooting

- **Nothing happens on F10.** Check for the green **H** icon in the system tray. Try **Fn + F10** or **Ctrl + Alt + X**. If Photoshop runs as administrator, the script must too.
- **It says "No corners found".** Make sure that the crop is drawn and at least one corner is visible, then press **Tab**. If it still finds none, your display scaling may draw the corners differently. Click a corner to select it instead.
- **It says "W/H/Resolution not found".** The script recognizes the options bar by how it looks. It was made with Photoshop's dark gray theme, and a different theme or display scaling may not match. Fill in the values yourself and set `AutoFill` to `false`.
- **Tab skips a corner.** That corner is probably out of view. Scroll until you see it, then press **Tab**.
- **The corner jumps several pixels.** Turn off **View > Snap**, then try a higher `SettleDelay`.
- **Antivirus quarantines the script.** Norton has flagged it as `IDP.Generic`, probably because it listens for keys and controls the mouse. The script is plain text, so you can read it before deciding. If you allow it, make an exception for this one file, not for AutoHotkey or a whole folder.

## License

[MIT](LICENSE)

This project is not affiliated with or endorsed by Adobe or AutoHotkey.
