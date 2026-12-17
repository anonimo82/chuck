// Transform each plane point into projector space. Divide by depth and sample only inside the projected rectangle.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
for (0 => int y; y<48; y++) for (0 => int x; x<64; x++) {
    0.8+0.03*y => float z;
    (x-32-0.18*y)/(22*z)+0.5 => float u;
    (y-24)/(25*z)+0.5 => float v;
    canvas.setPixel(x,y,@(0.12,0.12,0.17));
    if (u>=0 && u<1 && v>=0 && v<1 && ((u*10)$int+(v*10)$int)%2)
        canvas.setPixel(x,y,@(0.7,0.75,0.36));
}
canvas.present(me);
