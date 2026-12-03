// Simula raccolta, produzione e attacco a ogni tick. Usa b per addestrare un'unità se ci sono materiali, a per attaccare con la squadra.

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
    <<< "materiali, squadra, base rivale",scorte,squadra,Math.max(0,base) $ int >>>;
    80::ms => now;
}
