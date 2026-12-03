// Differenzia la mappa di altezze lungo entrambi gli assi. Usa la normale perturbata per variare la luce senza cambiare la sagoma.

@import "../supporto/Tela.ck";
Tela tela;
tela.apri(64,48);
fun float altezza(int x,int y) { return 2*Math.sin(x*0.36)*Math.cos(y*0.26); }
for (0 => int y; y<48; y++) for (0 => int x; x<64; x++) {
    (altezza(x+1,y)-altezza(x-1,y))/2 => float dx;
    (altezza(x,y+1)-altezza(x,y-1))/2 => float dy;
    Math.max(0,(-0.55*dx+0.82)/Math.sqrt(1+dx*dx+dy*dy)) => float luce;
    tela.metti(x,y,(0.2+0.8*luce)*@(0.9,0.46,0.21));
}
tela.mostra(me);
