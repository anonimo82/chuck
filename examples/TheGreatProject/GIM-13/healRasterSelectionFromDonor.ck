// GIM-13.04: heal a selected pixel while correcting the donor color locally.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
RasterImage donor;
check(image.importPixels(3,1,[100,100,100,255,0,0,0,255,100,100,100,255]) &&
      donor.importPixels(3,1,[50,50,50,255,50,50,50,255,50,50,50,255]),"prepare a dark defect and a uniform donor");
check(image.healSelection(donor,[0.0,1.0,0.0],0,0,1,1.0),"heal only the defective center");
check(image.pixelAt(1,0,0)==75 && image.pixelAt(0,0,0)==100,"apply the surrounding color correction");
<<< "healed center and unchanged neighbor",image.pixelAt(1,0,0),image.pixelAt(0,0,0) >>>;
