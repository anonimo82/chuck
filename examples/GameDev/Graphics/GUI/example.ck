// Use the same rectangle for drawing and hit testing. Activate the button on release if the press began inside it.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
[8,30,32,31] @=> int mx[];
[9,22,22,22] @=> int my[];
[0,1,1,0] @=> int down[];
0 => int before;
0 => int armed;
0 => int active;
for (0 => int i; i<down.size(); i++) {
    mx[i]>=20 && mx[i]<44 && my[i]>=16 && my[i]<32 => int inside;
    if (down[i] && !before) inside => armed;
    if (!down[i] && before && armed && inside) !active => active;
    down[i] => before;
    canvas.fillRect(0,0,64,48,@(0.12,0.16,0.23));
    canvas.fillRect(20,16,24,16,@(0.24+0.3*armed,0.35+0.5*active,0.6));
    canvas.fillCircle(mx[i],my[i],2,@(1,1,1));
}
<<< "button active",active >>>;
canvas.present(me);
