// Muovi la guardia lungo una pattuglia. Traccia la linea visiva fino alla prima parete. Usa d per avanzare e il punto per aspettare.

"d.ddddd" => string mosse;
if (me.args()) me.arg(0) => mosse;
0 => int agente;
[6,5,4,5] @=> int pattuglia[];
[1,-1,-1,1] @=> int sguardo[];
for (0 => int i; i < mosse.length(); i++) {
    if (mosse.charAt(i)==100) agente++;
    i%pattuglia.size() => int passo;
    pattuglia[passo] => int guardia;
    sguardo[passo] => int verso;
    for (0 => int d; d <= 3; d++) {
        guardia+d*verso => int cella;
        if (cella==3) break;
        if (cella==agente) {
            <<< "allarme",agente >>>;
            me.exit();
        }
    }
    <<< "posizione agente e guardia",agente,guardia >>>;
    if (agente >= 7) break;
}
