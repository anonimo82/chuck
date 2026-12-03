// GIM-19.15: compose a directional wind-style streak from horizontal raster edges.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(8,1,[0,0,0,255,0,0,0,255,255,255,255,255,0,0,0,255,0,0,0,255,0,0,0,255,0,0,0,255,0,0,0,255]), "import the source pixels");

// Detect bright rising edges on a snapshot and stretch them to the right.
int edgeColors[8];
for(1=>int x; x<8; x++) {
    if(image.pixelAt(x,0,0)-image.pixelAt(x-1,0,0)>100)
        image.pixelAt(x,0,0)=>edgeColors[x];
}
for(1=>int x; x<6; x++) {
    if(edgeColors[x]>0) {
        for(1=>int distance; distance<=2; distance++) {
            edgeColors[x]/(distance+1)=>int shade;
            check(image.setPixel(x+distance,0,shade,shade,shade,255), "deposit a fading edge trail");
        }
    }
}
check(image.pixelAt(3,0,0)==127 && image.pixelAt(4,0,0)==85 && image.pixelAt(5,0,0)==0,
      "leave a short rightward trail");
<<< "trail intensities",image.pixelAt(3,0,0),image.pixelAt(4,0,0) >>>;
