// Interpolate each bone's local pose, then build the chain. Here the angles already share a continuous range.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
[0.0,0.8] @=> float posaA[];
[1.6,-0.5] @=> float posaB[];
for (0 => int i; i<5; i++) {
    i/4.0 => float peso;
    posaA[0]*(1-peso)+posaB[0]*peso => float a;
    a+posaA[1]*(1-peso)+posaB[1]*peso => float b;
    4+13*i => int x;
    x+8*Math.cos(a) => float cx;
    16+8*Math.sin(a) => float cy;
    tela.linea(x,16,cx$int,cy$int,@(0.45,0.9,0.8));
    tela.linea(cx$int,cy$int,(cx+8*Math.cos(b))$int,(cy+8*Math.sin(b))$int,@(0.7,0.6,1));
}
tela.mostra(me);
