// Applica il danno a ciascun nemico che interseca la finestra. Per un boss sottrai una quota invece di eliminare l'intera vita.

[-2,3,9,13] @=> int posizioni[];
[30,30,200,40] @=> int vita[];
for (0 => int i; i < vita.size(); i++) {
    if (posizioni[i]+1 > 0 && posizioni[i]-1 < 10) {
        if (i == 2) Math.max(0, vita[i]-70) $ int => vita[i];
        else 0 => vita[i];
    }
    <<< "nemico e vita", i, vita[i] >>>;
}
