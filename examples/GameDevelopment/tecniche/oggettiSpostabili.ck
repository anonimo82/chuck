// Verifica la prossima cella della cassa prima di muovere entrambi gli oggetti. Se c'è un ostacolo, conserva tutte le posizioni.

1 => int giocatore;
2 => int cassa;
5 => int muro;
for (0 => int i; i < 5; i++) {
    giocatore+1 => int avanti;
    if (avanti == cassa && cassa+1 != muro) {
        cassa++;
        giocatore++;
    }
    <<< "giocatore e cassa",giocatore,cassa >>>;
}
