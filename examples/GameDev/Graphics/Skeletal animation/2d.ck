// Evaluate the local pose and apply the parent's rotation to obtain the child's world-space pose.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
for (0 => int i; i<5; i++) {
    1.0+i*0.4 => float radice;
    radice-1.0+i*0.25 => float figlio;
    12+10*i => int x;
    x+11*Math.cos(radice) => float sx;
    14+11*Math.sin(radice) => float sy;
    tela.linea(x,14,sx$int,sy$int,@(0.4,0.8,1));
    tela.linea(sx$int,sy$int,(sx+9*Math.cos(figlio))$int,(sy+9*Math.sin(figlio))$int,@(0.85,0.45,1));
}
tela.mostra(me);
