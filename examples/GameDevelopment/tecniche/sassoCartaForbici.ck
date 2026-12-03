// Codifica sasso, carta e forbici in ordine ciclico. La differenza modulo tre distingue pareggio, vantaggio e svantaggio.

["sasso","carta","forbici"] @=> string tipo[];
for (0 => int a; a < 3; a++) {
    for (0 => int b; b < 3; b++) {
        (a-b+3)%3 => int d;
        <<< tipo[a], tipo[b], "esito", d == 1 ? 1 : (d == 2 ? -1 : 0) >>>;
    }
}
