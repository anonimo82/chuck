// Enter the ladder state when the character is in contact and the player presses up. Use the climbing speed and clamp the height at the top.

[0,1,1,1,1,1,1,1,0] @=> int su[];
0.0 => float y;
3.0 => float cima;
0 => int scala;
for (0 => int i; i < su.size(); i++) {
    // The character starts at the foot of the ladder.
    if (!scala && y==0 && su[i]) 1 => scala;
    if (scala && su[i]) Math.min(cima, y+0.5) => y;
    if (y==cima) 0 => scala;
    <<< "elevation", y, "climbing", scala >>>;
}
