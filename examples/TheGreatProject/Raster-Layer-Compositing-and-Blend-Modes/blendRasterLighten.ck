// GIM-03.12: composite two colors using lighten.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[64,128,192,255]),"prepare the backdrop color");
check(image.compositeMode(0,0,1,1,[128,64,32,255],1.0,9),"apply lighten blending");
check(Math.fabs(image.pixelAt(0,0,0)-128)<=1,"check the resulting color");
<<< "blended RGB",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2) >>>;
