// Feed recorded actions into the same update function used during play. Stop playback on the first human input.

fun int update(int x, int action) {
    return Math.max(0, Math.min(8, x + action)) $ int;
}
[1,1,0,1,-1] @=> int recording[];
0 => int x;
for (0 => int i; i < recording.size(); i++) {
    if (i == 4) {
        <<< "control returned to player" >>>;
        break;
    }
    update(x, recording[i]) => x;
    <<< "demo", x >>>;
}
