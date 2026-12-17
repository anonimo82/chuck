// Keep a heat grid. Each pixel gathers heat from the row below and loses some at every step.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
float calore[3072];
for (0 => int frame; frame<40; frame++) {
    for (0 => int y; y<47; y++) for (1 => int x; x<63; x++) {
        (y+1)*64+x => int i;
        Math.max(0,(calore[i-1]+calore[i]+calore[i+1])/3-0.022) => calore[y*64+x];
    }
    for (14 => int x; x<50; x++) 0.7+0.3*Math.sin(x*1.7+frame*2.7) => calore[47*64+x];
}
for (0 => int y; y<48; y++) for (0 => int x; x<64; x++) {
    calore[y*64+x] => float c;
    tela.metti(x,y,@(c,0.7*c*c,0.24*c*c*c));
}
tela.mostra(me);
