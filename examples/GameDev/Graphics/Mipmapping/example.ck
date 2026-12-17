// Repeatedly downsample the texture by averaging four texels. The four strips sample progressively smaller levels.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
float level[64];
for (0 => int i; i<64; i++) (i+i/8)%2 => level[i];
8 => int n;
for (0 => int lod; lod<4; lod++) {
    for (0 => int y; y<48; y++)
        for (0 => int x; x<16; x++) {
            level[(y% n)*n+(x%n)] => float v;
            canvas.setPixel(lod*16+x,y,@(v,v,v));
        }
    if (n>1) {
        n/2 => int halfSize;
        for (0 => int y; y<halfSize; y++) for (0 => int x; x<halfSize; x++) {
            2*y*n+2*x => int i;
            (level[i]+level[i+1]+level[i+n]+level[i+n+1])/4 => level[y*halfSize+x];
        }
        halfSize => n;
    }
}
canvas.present(me);
