// GIM-13.06: lighten only the selected region toward white.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[0,0,0,255,0,0,0,255]),"start with two black pixels");
check(image.retouchSelection([0.0,1.0],0,0,0.5,0.0),"lighten the selected right pixel");
check(image.pixelAt(0,0,0)==0 && image.pixelAt(1,0,0)==128,"verify the local brighten effect");
<<< "unselected and lightened gray",image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
