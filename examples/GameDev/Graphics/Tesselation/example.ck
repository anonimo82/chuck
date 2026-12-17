// Subdivide the UV domain and split each quad into two triangles. Evaluate the surface deformation at the new vertices.

@import "../../../GameDevelopment/support/PixelCanvas.ck";
PixelCanvas tela;
tela.apri(64,48);
fun int quota(int x,int y) { return (y+3*Math.sin(x*0.21))$int; }
for (6 => int y; y<38; 8 +=> y)
    for (8 => int x; x<56; 8 +=> x) {
        tela.linea(x,quota(x,y),x+8,quota(x+8,y),@(0.3,0.85,1));
        tela.linea(x,quota(x,y),x,quota(x,y+8),@(0.45,0.65,0.9));
        tela.linea(x,quota(x,y),x+8,quota(x+8,y+8),@(0.85,0.4,0.7));
    }
tela.mostra(me);
