// Evaluate the local pose and apply the parent's rotation to obtain the child's world-space pose.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
for (0 => int i; i<5; i++) {
    1.0+i*0.4 => float root;
    root-1.0+i*0.25 => float child;
    12+10*i => int x;
    x+11*Math.cos(root) => float sx;
    14+11*Math.sin(root) => float sy;
    canvas.drawLine(x,14,sx$int,sy$int,@(0.4,0.8,1));
    canvas.drawLine(sx$int,sy$int,(sx+9*Math.cos(child))$int,(sy+9*Math.sin(child))$int,@(0.85,0.45,1));
}
canvas.present(me);
