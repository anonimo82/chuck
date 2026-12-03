// Ricostruisci la normale della sfera a ogni pixel. Il prodotto scalare con la direzione luminosa dà l'illuminazione diffusa.

@import "../supporto/Tela.ck";
Tela tela;
tela.apri(64,48);
@(-0.4,-0.5,0.75) => vec3 luce;
for (0 => int y; y<48; y++) for (0 => int x; x<64; x++) {
    (x-32)/18.0 => float u;
    (y-24)/18.0 => float v;
    1-u*u-v*v => float z2;
    if (z2>=0) {
        @(u,v,Math.sqrt(z2)) => vec3 normale;
        0.1+0.9*Math.max(0,normale.dot(luce)) => float d;
        tela.metti(x,y,d*@(0.42,0.83,1));
    }
}
tela.mostra(me);
