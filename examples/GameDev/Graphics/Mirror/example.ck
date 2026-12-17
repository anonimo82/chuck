// Reflect the scene across the mirror plane. Copy only the pixels that fall inside the reflective area.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
tela.rett(0,24,64,24,@(0.12,0.24,0.31));
tela.disco(25,11,6,@(0.9,0.45,0.27));
tela.rett(37,8,6,14,@(0.45,1,0.8));
for (24 => int y; y<48; y++) for (12 => int x; x<52; x++)
    tela.metti(x,y,@(0.12,0.24,0.31)+0.66*tela.leggi(x,47-y));
tela.mostra(me);
