// Use the same rectangle for drawing and hit testing. Activate the button on release if the press began inside it.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
[8,30,32,31] @=> int mx[];
[9,22,22,22] @=> int my[];
[0,1,1,0] @=> int giu[];
0 => int prima;
0 => int armato;
0 => int attivo;
for (0 => int i; i<giu.size(); i++) {
    mx[i]>=20 && mx[i]<44 && my[i]>=16 && my[i]<32 => int dentro;
    if (giu[i] && !prima) dentro => armato;
    if (!giu[i] && prima && armato && dentro) !attivo => attivo;
    giu[i] => prima;
    tela.rett(0,0,64,48,@(0.12,0.16,0.23));
    tela.rett(20,16,24,16,@(0.24+0.3*armato,0.35+0.5*attivo,0.6));
    tela.disco(mx[i],my[i],2,@(1,1,1));
}
<<< "button active",attivo >>>;
tela.mostra(me);
