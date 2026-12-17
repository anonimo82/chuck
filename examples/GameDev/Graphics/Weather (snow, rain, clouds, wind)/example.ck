// Use separate layers for clouds, rain, and snow. Wind tilts raindrops and moves snowflakes more slowly.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
canvas.fillRect(0,0,64,48,@(0.12,0.18,0.27));
for (0 => int i; i<6; i++) canvas.fillCircle(6+10*i,7+i%3,6,@(0.38,0.42,0.51));
for (0 => int i; i<30; i++) {
    (i*19+5)%64 => int x;
    14+(i*11)%34 => int y;
    if (x<32) canvas.drawLine(x,y,x+2,y+5,@(0.38,0.62,0.91));
    else canvas.fillCircle(x+(i%3),y,1,@(0.87,0.94,1));
}
canvas.present(me);
