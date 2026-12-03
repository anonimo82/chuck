// Mappa la posizione orizzontale sulla quota del gradino e ammetti il passo se il dislivello rientra nell'altezza massima.

[0.0,0.2,0.4,0.6,1.4] @=> float quota[];
0 => int x;
while (x+1 < quota.size() && quota[x+1]-quota[x] <= 0.25) {
    x++;
    <<< "passo",x,quota[x] >>>;
}
<<< "gradino troppo alto a",x+1 >>>;
