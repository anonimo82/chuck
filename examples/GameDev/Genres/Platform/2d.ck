// Apply gravity each tick and snap the character to the landing height on contact. Use d to advance and j to jump across the gap.

"ddjdddddddd" => string mosse;
if (me.args()) me.arg(0) => mosse;
0 => int x;
0.0 => float y;
0.0 => float vy;
1 => int terra;
for (0 => int i; i < mosse.length(); i++) {
    if (mosse.charAt(i) == 106 && terra) {
        2.2 => vy;
        0 => terra;
    }
    if (mosse.charAt(i) == 100 || !terra) x++;
    0.6 -=> vy;
    vy +=> y;
    if ((x < 3 || x > 5) && y <= 0 && y-vy >= 0) {
        0 => y => vy;
        1 => terra;
    } else 0 => terra;
    <<< "x and elevation",x,y >>>;
    if (y < -3 || x >= 9) break;
}
