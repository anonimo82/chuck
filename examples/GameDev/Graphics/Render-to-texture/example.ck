// Draw into an off-screen buffer first. Sample it in a second pass to enlarge and tint the image.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
PixelCanvas outside;
outside.resize(16,16);
outside.fillCircle(8,8,6,@(0.4,0.9,1));
outside.drawLine(3,3,13,13,@(1,0.4,0.4));
for (0 => int y; y<32; y++) for (0 => int x; x<32; x++)
    canvas.setPixel(x+4,y+8,outside.getPixel(x/2,y/2));
for (0 => int y; y<16; y++) for (0 => int x; x<16; x++)
    canvas.setPixel(x+43,y+16,0.55*outside.getPixel(15-x,y));
canvas.present(me);
