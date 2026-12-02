// GLX-21.01: import a local PNG at a chosen placement.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.importEmbeddedPng(me.dir()+"../data/vector-swatch.png",4,4,12,12),"import the PNG swatch");
int intrinsic[2];
check(image.getEmbeddedImageSize(0,intrinsic) && intrinsic[0]==2 && intrinsic[1]==2,"read the original PNG dimensions");
<<< "original PNG dimensions",intrinsic[0],intrinsic[1] >>>;
