// Route input to the vehicle while the character occupies the seat. On exit, look for a free position next to the vehicle.

3 => int veicolo;
2 => int persona;
1 => int aBordo;
for (0 => int i; i < 5; i++) {
    if (i == 3 && veicolo+1 != 7) {
        veicolo+1 => persona;
        0 => aBordo;
    }
    if (aBordo) {
        veicolo++;
        veicolo => persona;
    }
    <<< "aboard, player, vehicle",aBordo,persona,veicolo >>>;
}
