// Add waves with different phases to animate the water surface. Use the height derivative to shade the crests.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
1.5 => float tempo;
for (0 => int x; x<64; x++) {
    2*Math.sin(0.3*x-tempo)+Math.sin(0.53*x+2*tempo) => float onda;
    (20+onda)$int => int y;
    0.6*Math.cos(0.3*x-tempo)+0.53*Math.cos(0.53*x+2*tempo) => float pendenza;
    tela.rett(x,y,1,48-y,@(0.12,0.54+0.12*pendenza,0.7));
    tela.metti(x,y,@(0.4,0.82,0.9));
}
tela.mostra(me);
