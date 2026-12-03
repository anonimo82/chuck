// Blocca la camera al cancello finché tutti gli obiettivi sono completati. Limita la posizione della camera, lasciando libero il personaggio.

[0, 0, 1, 2, 2] @=> int completati[];
for (0 => int frame; frame < completati.size(); frame++) {
    2 * frame => int richiesta;
    if (completati[frame] < 2 && richiesta > 3) 3 => richiesta;
    <<< "camera", richiesta, "obiettivi", completati[frame] >>>;
}
