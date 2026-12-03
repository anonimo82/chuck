// Conserva il prefisso della combinazione e l'istante dell'ultimo fronte. Azzera il progresso allo scadere della finestra.

["giu", "destra", "azione"] @=> string sequenza[];
["giu", "giu", "destra", "azione"] @=> string input[];
[0, 500, 620, 740] @=> int tempi[];
0 => int indice;
for (0 => int i; i < input.size(); i++) {
    if (i > 0 && tempi[i] - tempi[i-1] > 250) 0 => indice;
    if (input[i] == sequenza[indice]) indice++;
    else if (input[i] == sequenza[0]) 1 => indice;
    else 0 => indice;
    if (indice == sequenza.size()) {
        <<< "combo a ms", tempi[i] >>>;
        0 => indice;
    }
}
