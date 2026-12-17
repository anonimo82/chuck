// Integrate several positions over the exposure interval. Averaging the samples spreads the color along the motion path.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
for (0 => int y; y<48; y++) for (0 => int x; x<64; x++) {
    0 => int coperti;
    for (0 => int i; i<8; i++) {
        x-12-5*i => int dx;
        y-24 => int dy;
        if (dx*dx+dy*dy < 36) coperti++;
    }
    tela.metti(x,y,0.09*@(1,1,1)+coperti/8.0*@(0.22,0.7,0.85));
}
tela.mostra(me);
