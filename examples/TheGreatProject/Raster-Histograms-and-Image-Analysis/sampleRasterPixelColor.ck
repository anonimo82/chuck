// GIM-16.10: sample the RGBA values at one image coordinate.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,2,[10,20,30,255,40,50,60,255,70,80,90,255,100,110,120,255,130,140,150,255,160,170,180,255]),"prepare a two-row RGB image");

check(image.pixelAt(2,1,0)==160 && image.pixelAt(2,1,3)==255,"read the lower-right sample");
<<< "sampled RGBA",image.pixelAt(2,1,0),image.pixelAt(2,1,1),image.pixelAt(2,1,2),image.pixelAt(2,1,3) >>>;
