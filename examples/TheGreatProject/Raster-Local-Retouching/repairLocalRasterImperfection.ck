// GIM-13.12: heal a selected defect using matching donor detail.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
RasterImage donor;
check(image.importPixels(3,1,[80,80,80,255,0,0,0,255,80,80,80,255]) &&
      donor.importPixels(3,1,[80,80,80,255,100,100,100,255,80,80,80,255]),"prepare a defect and a donor with matching neighbors");
check(image.healSelection(donor,[0.0,1.0,0.0],0,0,1,1.0),"transfer clean detail into the selected pixel");
check(image.pixelAt(1,0,0)>0 && image.pixelAt(0,0,0)==80,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
