// Freeze the simulation while the overlay continues to pulse. Resume from the same position.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
0 => int x;
for (0 => int frame; frame<8; frame++) {
    frame>=3 && frame<6 => int pausa;
    if (!pausa) 4 +=> x;
    tela.rett(0,0,64,48,@(0.05,0.07,0.15));
    tela.disco(8+x,24,5,@(0.7,0.3,1));
    if (pausa) {
        (frame%2+1)*0.4 => float opacita;
        tela.rett(29,18,3,12,@(opacita,opacita,opacita));
        tela.rett(34,18,3,12,@(opacita,opacita,opacita));
    }
    <<< frame,pausa,x >>>;
    30::ms => now;
}
tela.mostra(me);
