// Transform world positions relative to the player into radar coordinates. Discard out-of-range contacts and project visible contacts onto the grid.

[10,12,16,1] @=> int x[];
[10,13,9,10] @=> int y[];
for (0 => int i; i < x.size(); i++) {
    x[i]-10 => int dx;
    y[i]-10 => int dy;
    if (dx*dx+dy*dy <= 25) <<< "radar pixel",5+dx,5-dy >>>;
}
