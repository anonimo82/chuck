// GIM-04.06: copy a component into another component.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[10,20,30,128,40,50,60,255]),"load two RGBA pixels");
check(image.copyChannel(0,2) && image.pixelAt(1,0,0)==40 &&
      image.pixelAt(1,0,2)==40,"copy red to blue");
<<< "matching red and blue",image.pixelAt(1,0,0),image.pixelAt(1,0,2) >>>;
