// Move a ball on a grid. Reverse its motion on contact with a wall, brick, or paddle. Digits set the paddle position.

int wall[7];
1 => wall[0] => wall[2] => wall[6];
"111141111131111" => string moves;
if (me.args()) me.arg(0) => moves;
for (int i; i < moves.length(); i++) {
    if (moves.charAt(i) < 48 || moves.charAt(i) > 54) {
        <<< "Use paddle columns 0 through 6." >>>;
        me.exit();
    }
}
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
        moves.charAt(i) - 48 => int paddle;
        if (Math.abs(x-paddle) > 1) {
            <<< "ball lost",remaining >>>;
            break;
        }
        if (x != paddle) {
            if (x > paddle) 1 => dx;
            else -1 => dx;
        }
        1 => dy;
    }
    <<< "ball and bricks",x,y,remaining >>>;
}
if (!remaining) <<< "All bricks cleared." >>>;
