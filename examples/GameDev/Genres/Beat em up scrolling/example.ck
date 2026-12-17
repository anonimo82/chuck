// Advance along a two-lane street. Enemies hold the gate shut. Use d to advance, w and s to change lanes, and j to attack.

"ddjwswjd" => string moves;
if (me.args()) me.arg(0) => moves;
[3,3] @=> int enemies[];
[1,1] @=> int health[];
0 => int x;
0 => int lane;
for (0 => int i; i < moves.length(); i++) {
    moves.charAt(i) => int keyCode;
    if (keyCode == 119) 1 => lane;
    if (keyCode == 115) 0 => lane;
    if (keyCode == 106 && enemies[lane]-x <= 1 && health[lane]) health[lane]--;
    if (keyCode == 100 && (x < 2 || health[0]+health[1] == 0)) x++;
    <<< "x, lane, enemies",x,lane,health[0]+health[1] >>>;
}
