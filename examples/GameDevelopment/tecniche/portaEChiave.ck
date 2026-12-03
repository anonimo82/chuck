// Consuma la chiave soltanto quando il giocatore interagisce vicino alla porta. Memorizza lo stato aperto per le interazioni successive.

0 => int chiavi;
0 => int aperta;
for (0 => int i; i < 4; i++) {
    if (i == 1) chiavi++;
    else if (i != 0 && !aperta && chiavi > 0) {
        chiavi--;
        1 => aperta;
    }
    <<< "porta e inventario",aperta,chiavi >>>;
}
