// Put the shots on a timeline. Advance the camera and fade according to the scene time.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
[10,30,51] @=> int centri[];
for (0 => int frame; frame<12; frame++) {
    frame/4 => int scena;
    (1+frame%4)/4.0 => float luce;
    tela.rett(0,0,tela.w,tela.h,@(0.08,0.14,0.25));
    tela.disco(centri[scena],24,8,@(luce,luce*0.7,0.3));
    <<< "shot",scena,"light",luce >>>;
    40::ms => now;
}
tela.mostra(me);
