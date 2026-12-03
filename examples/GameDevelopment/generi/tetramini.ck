// Ruota il pezzo nel suo spazio locale e valida tutte le celle. Dopo la caduta copia il pezzo nella griglia e compatta le righe complete. Passa :1:r per provare un pezzo a L ruotato e spostarlo di una colonna.

[0,1,0,1] @=> int px[];
[0,0,1,1] @=> int py[];
int griglia[24];
1 => griglia[0] => griglia[1];
2 => int x;
4 => int y;
if (me.args()) Std.atoi(me.arg(0)) => x;
if (me.args() > 1 && me.arg(1) == "r") {
    // Scambia il quadrato con una L e ruotala nel riquadro 3 x 3.
    [0,0,0,1] @=> px;
    [0,1,2,2] @=> py;
    for (0 => int i; i < px.size(); i++) {
        px[i] => int primaX;
        2-py[i] => px[i];
        primaX => py[i];
    }
}
fun int entra(int x, int y) {
    for (0 => int i; i < 4; i++) {
        x+px[i] => int a;
        y+py[i] => int b;
        if (a<0 || a>=4 || b<0 || b>=6 || griglia[b*4+a]) return 0;
    }
    return 1;
}
if (!entra(x,y)) me.exit();
while (entra(x,y-1)) y--;
for (0 => int i; i < 4; i++) 1 => griglia[(y+py[i])*4+x+px[i]];
0 => int scrittura;
for (0 => int r; r < 6; r++) {
    0 => int pieni;
    for (0 => int c; c < 4; c++) griglia[4*r+c] +=> pieni;
    if (pieni == 4) continue;
    for (0 => int c; c < 4; c++) griglia[4*r+c] => griglia[4*scrittura+c];
    scrittura++;
}
for (scrittura*4 => int i; i < griglia.size(); i++) 0 => griglia[i];
<<< "righe complete",6-scrittura >>>;
for (5 => int r; r>=0; r--) <<< griglia[4*r],griglia[4*r+1],griglia[4*r+2],griglia[4*r+3] >>>;
