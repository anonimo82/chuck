// GIM-26.02: use a relative offset field to translate a row.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[255,0,0,255,0,255,0,255,0,0,255,255]),"prepare red, green and blue source pixels");

check(image.mapCoordinates(3,1,[-1.0,0.0,-1.0,0.0,-1.0,0.0],1,0,0),"sample one pixel left of each destination");
check(image.pixelAt(0,0,3)==0 && image.pixelAt(1,0,0)==255,"check transparent padding and the shifted red");
<<< "left alpha and center red",image.pixelAt(0,0,3),image.pixelAt(1,0,0) >>>;
