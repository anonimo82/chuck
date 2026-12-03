// Separa il cursore provvisorio dall'avatar scelto. Conferma la selezione prima di leggere le statistiche iniziali.

["Vela", "Selce", "Malva"] @=> string nomi[];
[6, 4, 5] @=> int velocita[];
0 => int cursore;
[1, 1, -1] @=> int movimenti[];
for (0 => int i; i < movimenti.size(); i++) {
    (cursore + movimenti[i] + nomi.size()) % nomi.size() => cursore;
    <<< "anteprima", nomi[cursore] >>>;
}
<<< "confermato", nomi[cursore], velocita[cursore] >>>;
