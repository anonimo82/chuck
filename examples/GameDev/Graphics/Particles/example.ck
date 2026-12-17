// Update particle position, velocity, and lifetime at the simulation step. Draw only the particles that are still active.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
for (0 => int i; i<36; i++) {
    2*pi*i/36 => float a;
    4+i%6 => int vita;
    (i%10)+1 => int passo;
    if (passo<vita) {
        (32+2*passo*Math.cos(a))$int => int x;
        (24+2*passo*Math.sin(a)+0.08*passo*passo)$int => int y;
        (1-passo/(vita$float))*@(0.8,0.9,1) => vec3 c;
        tela.disco(x,y,1,c);
    }
}
tela.mostra(me);
