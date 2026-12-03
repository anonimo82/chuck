// Durante il trasporto calcola la posizione dall'ancoraggio del personaggio. Al rilascio restituisci l'oggetto alla simulazione fisica.

2.0 => float y;
0.0 => float velocita;
for (0 => int i; i < 8; i++) {
    if (i < 4) 2.5 + 0.1*i => y;
    else {
        0.98 -=> velocita;
        Math.max(0, y + 0.1*velocita) => y;
    }
    <<< "in mano", i < 4, "altezza", y >>>;
}
