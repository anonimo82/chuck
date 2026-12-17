// Simulate gathering, training, and attacking each tick. Use b to train a unit when supplies allow, and a to attack with the squad.

"bb.bb.aaaaaa" => string moves;
if (me.args()) me.arg(0) => moves;
3 => int supplies;
0 => int team;
12 => int base;
for (0 => int i; i < moves.length() && base > 0; i++) {
    supplies++;
    moves.charAt(i) => int t;
    if (t==98 && supplies>=4) {
        4 -=> supplies;
        team++;
    }
    if (t==97) team -=> base;
    <<< "supplies, squad, enemy base",supplies,team,Math.max(0,base) $ int >>>;
    80::ms => now;
}
