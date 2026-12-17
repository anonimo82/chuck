// Encode glyphs as bit masks. Iterate over rows and columns, then advance the cursor after each glyph.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
[0x0BD,0x1AE,0x1D2] @=> int glifi[];
for (0 => int g; g<glifi.size(); g++)
    for (0 => int y; y<3; y++)
        for (0 => int x; x<3; x++)
            if ((glifi[g] >> (8-y*3-x)) & 1)
                tela.rett(5+18*g+4*x,16+4*y,4,4,@(0.52,0.95,0.64));
tela.mostra(me);
