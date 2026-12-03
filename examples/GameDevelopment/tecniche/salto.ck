// Applica l'impulso al fronte del pulsante quando sei a terra. Accorcia il salto se il pulsante viene rilasciato durante la salita.

[0,1,1,0,0,0,0,0,0,0,0,0,0,0] @=> int tasto[];
0.0 => float y;
0.0 => float vy;
for (1 => int i; i < tasto.size(); i++) {
    if (tasto[i] && !tasto[i-1] && y == 0) 7.0 => vy;
    if (!tasto[i] && tasto[i-1] && vy > 3) 3 => vy;
    0.98 -=> vy;
    Math.max(0, y+0.1*vy) => y;
    if (y == 0) 0 => vy;
    <<< "quota", y >>>;
}
