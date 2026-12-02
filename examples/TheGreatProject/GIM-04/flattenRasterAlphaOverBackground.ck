// GIM-04.09: bake transparency onto an opaque background.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[10,20,30,128,40,50,60,255]),"load two RGBA pixels");
check(image.makeOpaque(255,255,255) && image.pixelAt(0,0,3)==255 &&
      image.pixelAt(0,0,0)>10,"composite the translucent pixel over white");
<<< "flattened red and alpha",image.pixelAt(0,0,0),image.pixelAt(0,0,3) >>>;
