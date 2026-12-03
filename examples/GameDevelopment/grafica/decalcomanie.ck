// Proietta una maschera nel rettangolo locale della superficie e miscela il timbro usando la sua opacità.

@import "../supporto/Tela.ck";
Tela tela;
tela.apri(64,48);
tela.rett(0,0,64,48,@(0.56,0.62,0.66));
for (0 => int y; y<48; y++) for (0 => int x; x<64; x++) {
    (x-28)/15.0 => float u;
    (y-24)/8.0 => float v;
    Math.max(0,1-u*u-v*v) => float alfa;
    tela.metti(x,y,(1-alfa)*tela.leggi(x,y)+alfa*@(0.27,0.18,0.4));
}
tela.mostra(me);
