// GIM-03.11: composite two colors using subtraction.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;

check(image.importPixels(1,1,[64,128,192,255]),"prepare a mid-tone backdrop");
check(image.compositeMode(0,0,1,1,[128,64,32,255],1.0,8),"blend the source in subtraction mode");
check(Math.fabs(image.pixelAt(0,0,0)-0)<=1,"verify the expected red channel");
<<< "resulting RGB",image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,2) >>>;
