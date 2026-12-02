// GIM-03.16: composite two colors using luminosity.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[100,100,100,255]),"prepare the backdrop color");
check(image.compositeMode(0,0,1,1,[200,200,200,255],1.0,13),"apply luminosity blending");
check(Math.fabs(image.pixelAt(0,0,0)-200)<=1,"check the resulting color");
<<< "blended RGB",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2) >>>;
