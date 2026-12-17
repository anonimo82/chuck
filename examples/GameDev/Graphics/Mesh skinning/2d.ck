// Apply both bone transforms to every vertex and combine the results using normalized weights.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
for (0 => int i; i<25; i++) {
    i/24.0 => float peso;
    i+10 => int x;
    for (0 => int lato; lato<2; lato++) {
        18+7*lato => int y;
        x-22 => float dx;
        y-21 => float dy;
        22+0.7*dx-0.714*dy => float bx;
        21+0.714*dx+0.7*dy => float by;
        tela.disco(((1-peso)*x+peso*bx)$int,((1-peso)*y+peso*by)$int,1,@(0.77,0.63,1));
    }
}
tela.mostra(me);
