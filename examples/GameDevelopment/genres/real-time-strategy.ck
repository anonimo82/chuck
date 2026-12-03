// Simulate gathering, training, and attacking each tick. Use b to train a unit when supplies allow, and a to attack with the squad.

"bb.bb.aaaaaa" => string mosse;
if (me.args()) me.arg(0) => mosse;
3 => int scorte;
0 => int squadra;
12 => int base;
for (0 => int i; i < mosse.length() && base > 0; i++) {
    scorte++;
    mosse.charAt(i) => int t;
    if (t==98 && scorte>=4) {
        4 -=> scorte;
        squadra++;
    }
    if (t==97) squadra -=> base;
    <<< "supplies, squad, enemy base",scorte,squadra,Math.max(0,base) $ int >>>;
    80::ms => now;
}
