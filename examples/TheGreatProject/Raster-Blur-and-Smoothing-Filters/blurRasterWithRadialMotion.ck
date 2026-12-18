// GIM-17.06: blur along a radial zoom trajectory.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(5,1,[0,0,0,255,0,0,0,255,255,255,255,255,0,0,0,255,0,0,0,255]),"place an impulse away from the zoom center");
check(image.filterSpatial([1.0,1.0,1.0,1.0,1.0],5,2,1.0,[0.0,0.0,0.5]),"filter the input pixels");
check(image.pixelAt(2,0,0)>0 && image.pixelAt(2,0,0)<255,"verify the result");
<<< "result",image.pixelAt(2,0,0) >>>;
