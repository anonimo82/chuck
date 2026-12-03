// Fai passare l'input al veicolo quando il personaggio occupa il sedile. All'uscita prova un punto libero vicino al mezzo.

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
    <<< "a bordo, persona, veicolo",aBordo,persona,veicolo >>>;
}
