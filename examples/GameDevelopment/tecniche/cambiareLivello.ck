// Sostituisci lo stato del livello al confine tra due aggiornamenti. Inizializza il punto di partenza e gli oggetti usando i dati della nuova mappa.

[1, 4] @=> int ingressi[];
[6, 9] @=> int uscite[];
0 => int livello;
ingressi[livello] => int x;
while (livello < uscite.size()) {
    if (x == uscite[livello]) {
        livello++;
        if (livello == uscite.size()) break;
        ingressi[livello] => x;
        <<< "nuovo livello e ingresso", livello, x >>>;
    } else x++;
}
<<< "fine della partita" >>>;
