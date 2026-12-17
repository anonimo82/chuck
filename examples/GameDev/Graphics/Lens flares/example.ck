// Place the lens flare elements along the line from the light to the center of the screen. Reduce their intensity when the light is occluded.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
12 => int luceX;
11 => int luceY;
0.7 => float visibile;
for (0 => int i; i<5; i++) {
    0.5*i => float t;
    (luceX+(32-luceX)*t)$int => int x;
    (luceY+(24-luceY)*t)$int => int y;
    tela.disco(x,y,5-i,visibile/(1+0.35*i)*@(1,0.56+0.09*i,0.45));
}
tela.mostra(me);
