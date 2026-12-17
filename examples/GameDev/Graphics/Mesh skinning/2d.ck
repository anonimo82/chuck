// Apply both bone transforms to every vertex and combine the results using normalized weights.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
for (0 => int i; i<25; i++) {
    i/24.0 => float weight;
    i+10 => int x;
    for (0 => int side; side<2; side++) {
        18+7*side => int y;
        x-22 => float dx;
        y-21 => float dy;
        22+0.7*dx-0.714*dy => float bx;
        21+0.714*dx+0.7*dy => float by;
        canvas.fillCircle(((1-weight)*x+weight*bx)$int,((1-weight)*y+weight*by)$int,1,@(0.77,0.63,1));
    }
}
canvas.present(me);
