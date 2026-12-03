// Scorri a velocità costante. Salta con j prima di ciascun ostacolo e chiudi la partita se la quota è insufficiente.

"..j......j.." => string mosse;
if (me.args()) me.arg(0) => mosse;
0.0 => float y;
0.0 => float vy;
for (0 => int i; i < mosse.length(); i++) {
    if (mosse.charAt(i)==106 && y==0) 2 => vy;
    0.55 -=> vy;
    Math.max(0,y+vy) => y;
    if (y==0) 0 => vy;
    <<< "distanza e altezza",i+1,y >>>;
    if ((i==3 || i==9) && y<1.0) {
        <<< "ostacolo urtato" >>>;
        break;
    }
}
