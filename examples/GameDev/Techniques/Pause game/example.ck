// Freeze the simulation while the overlay continues to pulse. Resume from the same position.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
0 => int x;
for (0 => int frame; frame<8; frame++) {
    frame>=3 && frame<6 => int paused;
    if (!paused) 4 +=> x;
    canvas.fillRect(0,0,64,48,@(0.05,0.07,0.15));
    canvas.fillCircle(8+x,24,5,@(0.7,0.3,1));
    if (paused) {
        (frame%2+1)*0.4 => float opacity;
        canvas.fillRect(29,18,3,12,@(opacity,opacity,opacity));
        canvas.fillRect(34,18,3,12,@(opacity,opacity,opacity));
    }
    <<< frame,paused,x >>>;
    30::ms => now;
}
canvas.present(me);
