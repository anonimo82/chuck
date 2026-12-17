// Reflect the view ray about the sphere normal. Use the reflected direction to sample a synthetic environment.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas canvas;
canvas.resize(64,48);
@(0,0,-1) => vec3 view;
for (0 => int y; y<48; y++) for (0 => int x; x<64; x++) {
    (x-32)/18.0 => float u;
    (y-24)/18.0 => float v;
    1-u*u-v*v => float z2;
    if (z2>=0) {
        @(u,v,Math.sqrt(z2)) => vec3 normal;
        view-2*normal.dot(view)*normal => vec3 reflection;
        if (reflection.y < 0) canvas.setPixel(x,y,@(0.2,0.55,0.92));
        else canvas.setPixel(x,y,@(0.4+0.2*Math.sin(8*reflection.x),0.29,0.18));
    }
}
canvas.present(me);
