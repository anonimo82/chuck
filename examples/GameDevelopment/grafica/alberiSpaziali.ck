// Suddividi lo spazio in nodi figli e visita quelli che intersecano la query. Questa dimostrazione usa una sola suddivisione. In un albero completo ripeti la stessa operazione all'interno dei figli densi.

@import "../supporto/Tela.ck";
Tela tela;
tela.apri(64,48);
[5,12,41,38,28,58,50] @=> int xx[];
[8,29,25,11,38,42,30] @=> int yy[];
[9,11,23,3,7,30,9] @=> int zz[];
int quadrante[7];
int ottante[7];
for (0 => int i; i<xx.size(); i++) {
    (xx[i]>=32)+2*(yy[i]>=24) => quadrante[i];
    quadrante[i]+4*(zz[i]>=16) => ottante[i];
}
tela.linea(32,0,32,47,@(0.3,0.3,0.4));
tela.linea(0,24,63,24,@(0.3,0.3,0.4));
// La query ricade tutta nel quadrante 3 e nell'ottante 7.
for (0 => int i; i<xx.size(); i++) {
    if (quadrante[i] != 3 || xx[i]>=55 || yy[i]>=38) {
        tela.disco(xx[i],yy[i],2,@(0.4,0.45,0.7));
        continue;
    }
    <<< "query quadtree",i >>>;
    if (ottante[i]==7 && zz[i]<28) {
        <<< "query octree",i >>>;
        tela.disco(xx[i],yy[i],3,@(0.8,1,0.3));
    } else tela.disco(xx[i],yy[i],2,@(0.45,0.7,1));
}
tela.mostra(me);
