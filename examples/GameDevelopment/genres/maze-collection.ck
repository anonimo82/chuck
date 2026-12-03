// Collect a dot on the first visit to a cell. Move the guard after each command and end the game if both occupy the same cell. Use wasd to move.

["#####","#...#","#.#.#","#...#","#####"] @=> string mappa[];
"ddssaa" => string mosse;
if (me.args()) me.arg(0) => mosse;
int raccolte[25];
1 => int x => int y;
[18,17,16,11,6,7,8,13] @=> int giro[];
0 => int punti;
for (0 => int i; i < mosse.length(); i++) {
    mosse.charAt(i) => int t;
    x+(t==100)-(t==97) => int nx;
    y+(t==115)-(t==119) => int ny;
    if (mappa[ny].charAt(nx) != 35) {
        nx => x;
        ny => y;
    }
    5*y+x => int cella;
    if (!raccolte[cella]) {
        1 => raccolte[cella];
        punti++;
    }
    <<< "cell and score",cella,punti >>>;
    if (giro[i%giro.size()] == cella || punti == 8) break;
}
