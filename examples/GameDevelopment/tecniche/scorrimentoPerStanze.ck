// Dividi il mondo in stanze della stessa larghezza. Calcola la camera dalle coordinate della stanza e ricava la posizione locale.

[2,7,8,15,16,14] @=> int passi[];
8 => int larghezza;
-1 => int stanza;
for (0 => int i; i < passi.size(); i++) {
    passi[i] / larghezza => int nuova;
    if (nuova != stanza) <<< "carica stanza", nuova >>>;
    nuova => stanza;
    <<< "camera e x locale", stanza*larghezza, passi[i]%larghezza >>>;
}
