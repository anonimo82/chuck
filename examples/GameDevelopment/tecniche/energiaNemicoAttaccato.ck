// Aggiorna l'HUD usando l'ID del bersaglio dell'ultimo colpo. Limita i punti vita a zero.

[60,90,35] @=> int vita[];
[1,1,2] @=> int bersagli[];
for (0 => int i; i < bersagli.size(); i++) {
    bersagli[i] => int id;
    Math.max(0, vita[id] - 25) $ int => vita[id];
    <<< "HUD nemico", id, "vita", vita[id] >>>;
}
