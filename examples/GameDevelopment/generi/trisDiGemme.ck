// Scambia due gemme adiacenti e marca tutte le triple prima di rimuoverle. Applica la gravità colonna per colonna e riempi i vuoti con una sequenza procedurale.

[1,1,2, 2,3,1, 3,2,3] @=> int griglia[];
2 => int a;
5 => int b;
if (me.args() == 2) {
    Std.atoi(me.arg(0)) => a;
    Std.atoi(me.arg(1)) => b;
}
if (a < 0 || b < 0 || a >= 9 || b >= 9 || Math.fabs(a%3-b%3)+Math.fabs(a/3-b/3) != 1) me.exit();
griglia[a] => int temporaneo;
griglia[b] => griglia[a];
temporaneo => griglia[b];
int rimosse[9];
for (0 => int i; i < 3; i++) {
    if (griglia[3*i] == griglia[3*i+1] && griglia[3*i] == griglia[3*i+2])
        1 => rimosse[3*i] => rimosse[3*i+1] => rimosse[3*i+2];
    if (griglia[i] == griglia[i+3] && griglia[i] == griglia[i+6])
        1 => rimosse[i] => rimosse[i+3] => rimosse[i+6];
}
0 => int punti;
for (0 => int x; x < 3; x++) {
    2 => int riga;
    for (2 => int y; y >= 0; y--) {
        if (rimosse[y*3+x]) punti++;
        else {
            griglia[y*3+x] => griglia[riga*3+x];
            riga--;
        }
    }
    while (riga >= 0) {
        (x+riga)%3+1 => griglia[riga*3+x];
        riga--;
    }
}
if (!punti) {
    griglia[a] => griglia[b];
    temporaneo => griglia[a];
}
for (0 => int y; y < 3; y++) <<< griglia[3*y],griglia[3*y+1],griglia[3*y+2] >>>;
<<< "punti",punti >>>;
