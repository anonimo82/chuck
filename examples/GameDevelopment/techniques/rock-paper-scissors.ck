// Encode rock, paper, and scissors in cyclic order. The difference modulo three distinguishes ties, wins, and losses.

["rock","paper","scissors"] @=> string tipo[];
for (0 => int a; a < 3; a++) {
    for (0 => int b; b < 3; b++) {
        (a-b+3)%3 => int d;
        <<< tipo[a], tipo[b], "outcome", d == 1 ? 1 : (d == 2 ? -1 : 0) >>>;
    }
}
