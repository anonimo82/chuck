// Ricorda il massimo spostamento della camera. Impedisci al personaggio di uscire dietro il nuovo bordo sinistro.

[2,5,8,7,3,11] @=> int richieste[];
0 => int camera;
for (0 => int i; i < richieste.size(); i++) {
    Math.max(camera, richieste[i]-2) $ int => camera;
    <<< "camera e giocatore", camera, Math.max(camera, richieste[i]) $ int >>>;
}
