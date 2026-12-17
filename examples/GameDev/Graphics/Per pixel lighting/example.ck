// Reconstruct the sphere normal at every pixel. Its dot product with the light direction gives the diffuse lighting.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
@(-0.4,-0.5,0.75) => vec3 light;
for (0 => int y; y<48; y++) for (0 => int x; x<64; x++) {
    (x-32)/18.0 => float u;
    (y-24)/18.0 => float v;
    1-u*u-v*v => float z2;
    if (z2>=0) {
        @(u,v,Math.sqrt(z2)) => vec3 normal;
        0.1+0.9*Math.max(0,normal.dot(light)) => float d;
        canvas.setPixel(x,y,d*@(0.42,0.83,1));
    }
}
canvas.present(me);
