// Move a ball on a grid. Reverse its motion on contact with a wall, brick, or paddle. Digits set the paddle position.

int wall[7];
1 => wall[1] => wall[3] => wall[6];
"1111111111111111111111111" => string moves;
if (me.args()) me.arg(0) => moves;
3 => int x;
1 => int y;
1 => int dx => int dy;
3 => int remaining;
for (0 => int i; i < moves.length() && remaining; i++) {
    if (x+dx < 0 || x+dx >= wall.size()) -dx => dx;
    dx +=> x;
    if (y+dy == 4 && wall[x]) {
        0 => wall[x];
        remaining--;
        -1 => dy;
    }
    if (y+dy > 4) -1 => dy;
    dy +=> y;
    if (y == 0) {
        if (Math.fabs(x-(moves.charAt(i)-48)) > 1) {
            <<< "ball lost",remaining >>>;
            break;
        }
        1 => dy;
    }
    <<< "ball and bricks",x,y,remaining >>>;
}
