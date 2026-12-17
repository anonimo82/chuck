// Apply the impulse on the button's rising edge while grounded. Shorten the jump if the player releases the button while still rising.

[0,1,1,0,0,0,0,0,0,0,0,0,0,0] @=> int keyCode[];
0.0 => float y;
0.0 => float vy;
for (1 => int i; i < keyCode.size(); i++) {
    if (keyCode[i] && !keyCode[i-1] && y == 0) 7.0 => vy;
    if (!keyCode[i] && keyCode[i-1] && vy > 3) 3 => vy;
    0.98 -=> vy;
    Math.max(0, y+0.1*vy) => y;
    if (y == 0) 0 => vy;
    <<< "elevation", y >>>;
}
