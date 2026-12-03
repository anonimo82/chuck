// Track the matched combo prefix and the timestamp of the last press. Reset the match when the time window expires.

["down", "right", "action"] @=> string sequenza[];
["down", "down", "right", "action"] @=> string input[];
[0, 500, 620, 740] @=> int tempi[];
0 => int indice;
for (0 => int i; i < input.size(); i++) {
    if (i > 0 && tempi[i] - tempi[i-1] > 250) 0 => indice;
    if (input[i] == sequenza[indice]) indice++;
    else if (input[i] == sequenza[0]) 1 => indice;
    else 0 => indice;
    if (indice == sequenza.size()) {
        <<< "combo at ms", tempi[i] >>>;
        0 => indice;
    }
}
