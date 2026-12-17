// Apply gravity each tick and snap the character to the landing height on contact. Use d to advance and j to jump across the gap.

"ddjdddddddd" => string moves;
if (me.args()) me.arg(0) => moves;
0 => int x;
0.0 => float y;
0.0 => float vy;
1 => int ground;
for (0 => int i; i < moves.length(); i++) {
    if (moves.charAt(i) == 106 && ground) {
        2.2 => vy;
        0 => ground;
    }
    if (moves.charAt(i) == 100 || !ground) x++;
    0.6 -=> vy;
    vy +=> y;
    if ((x < 3 || x > 5) && y <= 0 && y-vy >= 0) {
        0 => y => vy;
        1 => ground;
    } else 0 => ground;
    <<< "x and elevation",x,y >>>;
    if (y < -3 || x >= 9) break;
}
