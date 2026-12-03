// Feed recorded actions into the same update function used during play. Stop playback on the first human input.

fun int aggiorna(int x, int azione) {
    return Math.max(0, Math.min(8, x + azione)) $ int;
}
[1,1,0,1,-1] @=> int registrazione[];
0 => int x;
for (0 => int i; i < registrazione.size(); i++) {
    if (i == 4) {
        <<< "control returned to player" >>>;
        break;
    }
    aggiorna(x, registrazione[i]) => x;
    <<< "demo", x >>>;
}
