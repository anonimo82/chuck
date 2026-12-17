// Compute the sun's elevation from the time of day. Interpolate the sky color using that elevation and show the moon during the night.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
0.68 => float ora;
Math.sin(2*pi*(ora-0.25)) => float sole;
Math.max(0,sole) => float giorno;
for (0 => int y; y<48; y++) {
    y/47.0 => float orizzonte;
    tela.rett(0,y,64,1,@(0.05,0.08,0.18)+giorno*@(0.25+0.35*orizzonte,0.48,0.7));
}
if (sole >= 0) tela.disco((ora*64)$int,(40-sole*34)$int,4,@(1,0.81,0.34));
else tela.disco((ora*64)$int,(40+sole*34)$int,4,@(0.74,0.81,0.96));
tela.mostra(me);
