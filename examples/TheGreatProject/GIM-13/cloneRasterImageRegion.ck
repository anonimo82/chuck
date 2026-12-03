// GIM-13.01: clone selected pixels from a separate source image.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
RasterImage donor;
check(donor.importPixels(2,1,[255,0,0,255,0,0,255,255]),"prepare a two-color clone source");
check(image.create(2,1),"create a transparent target");
check(image.cloneSelection(donor,[0.0,1.0],[1.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0],1.0,0,0,0),"clone only the second pixel");
check(image.pixelAt(0,0,3)==0 && image.pixelAt(1,0,2)==255,"retain the unselected target pixel");
<<< "unselected alpha and cloned blue",image.pixelAt(0,0,3),image.pixelAt(1,0,2) >>>;
