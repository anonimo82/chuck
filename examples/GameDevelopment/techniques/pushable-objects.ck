// Check the crate's destination cell before moving either object. Keep both positions if the path is blocked.

1 => int giocatore;
2 => int cassa;
5 => int muro;
for (0 => int i; i < 5; i++) {
    giocatore+1 => int avanti;
    if (avanti == cassa && cassa+1 != muro) {
        cassa++;
        giocatore++;
    }
    <<< "player and crate",giocatore,cassa >>>;
}
