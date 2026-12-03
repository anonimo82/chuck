// Accumula il tempo dei frame e simula a passi costanti. Durante la pausa scarta il tempo trascorso per evitare il recupero dei passi mancanti.

[16,24,16,16,33,16] @=> int frame[];
[0,0,1,1,0,0] @=> int pausa[];
0 => int accumulo;
0 => int passi;
for (0 => int i; i < frame.size(); i++) {
    frame[i]::ms => now;
    if (!pausa[i]) {
        frame[i] +=> accumulo;
        while (accumulo >= 16) {
            16 -=> accumulo;
            passi++;
        }
    }
    <<< "frame e tick simulati",i,passi >>>;
}
