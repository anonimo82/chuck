// Repeatedly downsample the texture by averaging four texels. The four strips sample progressively smaller levels.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
float livello[64];
for (0 => int i; i<64; i++) (i+i/8)%2 => livello[i];
8 => int n;
for (0 => int lod; lod<4; lod++) {
    for (0 => int y; y<48; y++)
        for (0 => int x; x<16; x++) {
            livello[(y% n)*n+(x%n)] => float v;
            tela.metti(lod*16+x,y,@(v,v,v));
        }
    if (n>1) {
        n/2 => int meta;
        for (0 => int y; y<meta; y++) for (0 => int x; x<meta; x++) {
            2*y*n+2*x => int i;
            (livello[i]+livello[i+1]+livello[i+n]+livello[i+n+1])/4 => livello[y*meta+x];
        }
        meta => n;
    }
}
tela.mostra(me);
