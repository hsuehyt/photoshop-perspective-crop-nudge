// Starts the corner nudge script when Photoshop opens.
// Keep this file in the same folder as PerspectiveCropNudge.ahk
(function () {
    var name = "PerspectiveCropNudge.ahk";
    var script = new File(new File($.fileName).parent.fsName + "/" + name);
    if (!script.exists) {
        alert("Corner nudge: could not find\n" + script.fsName);
        return;
    }
    if (!script.execute()) {
        alert("Corner nudge: could not start\n" + script.fsName);
    }
})();
