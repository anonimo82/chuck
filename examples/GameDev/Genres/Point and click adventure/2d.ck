// Coordinates are canvas pixels. Hit test the same rectangles used for drawing.
[8, 24, 42] @=> int left[];
[10, 12, 8] @=> int top[];
[9, 8, 12] @=> int width[];
[12, 10, 20] @=> int height[];
[10, 27, 45] @=> int clickX[];
[14, 14, 17] @=> int clickY[];
if (me.args() && me.arg(0) == "nokey") -1 => clickX[1];
0 => int key;
0 => int open;
for (int i; i < clickX.size(); i++) {
    for (int objectId; objectId < left.size(); objectId++) {
        if (clickX[i] < left[objectId] || clickX[i] >= left[objectId] + width[objectId]
            || clickY[i] < top[objectId] || clickY[i] >= top[objectId] + height[objectId]) continue;
        if (objectId == 0) <<< "The chalk mark points to the key." >>>;
        if (objectId == 1) { 1 => key; <<< "Key collected." >>>; }
        if (objectId == 2) {
            key => open;
            if (open) <<< "Greenhouse unlocked." >>>;
            else <<< "The greenhouse is locked." >>>;
        }
    }
}
<<< "Exit open:", open >>>;
