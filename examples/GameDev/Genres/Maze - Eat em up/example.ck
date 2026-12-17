// Collect a dot on the first visit to a cell. Move the guard after each command and end the game if both occupy the same cell. Use wasd to move.

["#####","#...#","#.#.#","#...#","#####"] @=> string map[];
"ddssaa" => string moves;
if (me.args()) me.arg(0) => moves;
int collected[25];
1 => int x => int y;
[18,17,16,11,6,7,8,13] @=> int lap[];
0 => int points;
for (0 => int i; i < moves.length(); i++) {
    moves.charAt(i) => int t;
    x+(t==100)-(t==97) => int nx;
    y+(t==115)-(t==119) => int ny;
    if (map[ny].charAt(nx) != 35) {
        nx => x;
        ny => y;
    }
    5*y+x => int cell;
    if (!collected[cell]) {
        1 => collected[cell];
        points++;
    }
    <<< "cell and score",cell,points >>>;
    if (lap[i%lap.size()] == cell || points == 8) break;
}
