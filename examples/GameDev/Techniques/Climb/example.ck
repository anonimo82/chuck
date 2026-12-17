// Enter the ladder state when the character is in contact and the player presses up. Use the climbing speed and clamp the height at the top.

[0,1,1,1,1,1,1,1,0] @=> int up[];
0.0 => float y;
3.0 => float top;
0 => int scale;
for (0 => int i; i < up.size(); i++) {
    // The character starts at the foot of the ladder.
    if (!scale && y==0 && up[i]) 1 => scale;
    if (scale && up[i]) Math.min(top, y+0.5) => y;
    if (y==top) 0 => scale;
    <<< "elevation", y, "climbing", scale >>>;
}
