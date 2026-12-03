// Proietta ogni bersaglio sul segmento e scegli quello con il primo punto d'ingresso. Usa l'impatto come origine delle scintille.

[7.0, 4.0, 2.0] @=> float xs[];
[0.0, 0.3, 2.0] @=> float ys[];
10.0 => float impatto;
-1 => int bersaglio;
for (0 => int i; i < xs.size(); i++) {
    if (Math.fabs(ys[i]) <= 0.5) {
        xs[i] - Math.sqrt(0.25 - ys[i]*ys[i]) => float ingresso;
        if (ingresso >= 0 && ingresso < impatto) {
            ingresso => impatto;
            i => bersaglio;
        }
    }
}
<<< "bersaglio e impatto", bersaglio, impatto >>>;
if (bersaglio >= 0) {
    for (0 => int i; i < 4; i++) {
        i * pi/2 => float angolo;
        <<< "scintilla", impatto, Math.cos(angolo), Math.sin(angolo) >>>;
    }
}
