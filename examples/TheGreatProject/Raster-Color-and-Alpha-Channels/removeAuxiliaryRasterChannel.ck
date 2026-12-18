// GIM-04.07: remove a scratch channel from an auxiliary collection.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[10,20,30,128,40,50,60,255]),"load two RGBA pixels");
int scratch[2][2];
check(image.extractChannel(0,scratch[0],0) && image.extractChannel(3,scratch[1],0),"retain two auxiliary arrays");
scratch.popBack();
check(scratch.size()==1 && scratch[0][1]==40 && image.pixelAt(0,0,3)==128,
      "drop the auxiliary alpha copy while preserving the RGBA image");
<<< "remaining scratch channels",scratch.size() >>>;
