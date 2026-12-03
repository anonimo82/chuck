// GIM-04.02: replace an entire channel while preserving the others.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[10,20,30,128,40,50,60,255]),"load two RGBA pixels");
check(image.writeChannel(1,[100,200]) && image.pixelAt(1,0,1)==200 &&
      image.pixelAt(1,0,0)==40,"write just the green values");
<<< "red and updated green",image.pixelAt(1,0,0),image.pixelAt(1,0,1) >>>;
