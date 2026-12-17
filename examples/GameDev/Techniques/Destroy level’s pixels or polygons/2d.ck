// Carve a disk out of the solid-pixel map and redraw the terrain. Use the same map for collision detection.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
int solido[3072];
for (0 => int y; y<tela.h; y++) for (0 => int x; x<tela.w; x++) {
    (x-32)*(x-32)+(y-26)*(y-26) => int distanza;
    y>=22 && distanza>100 => solido[y*tela.w+x];
    if (solido[y*tela.w+x]) tela.metti(x,y,@(0.35,0.64,0.24));
}
tela.mostra(me);
