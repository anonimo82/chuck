// Alterna azione del giocatore e risposta del nemico. Le pozioni sono limitate. Usa a per attaccare e p per curarti.

"aapaa" => string mosse;
if (me.args()) me.arg(0) => mosse;
12 => int eroe;
14 => int guardiano;
1 => int pozioni;
for (0 => int i; i < mosse.length() && eroe > 0 && guardiano > 0; i++) {
    if (mosse.charAt(i)==112 && pozioni) {
        Math.min(12,eroe+6) $ int => eroe;
        pozioni--;
    }
    if (mosse.charAt(i)==97) 4 -=> guardiano;
    if (guardiano > 0) 3 -=> eroe;
    <<< "eroe, guardiano, pozioni",Math.max(0,eroe) $ int,Math.max(0,guardiano) $ int,pozioni >>>;
}
if (guardiano <= 0) <<< "missione compiuta, +10 esperienza" >>>;
