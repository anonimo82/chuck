// GIM-34.07: copy a raster brush before recoloring it.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage brush,copy;
check(brush.createInkTip(3,3,200,40,30,0) && copy.copyFrom(brush,0),"copy the editable brush resource");
check(copy.fillChannel(0,20) && brush.pixelAt(1,1,0)==200 &&
      copy.pixelAt(1,1,0)==20,"recolor the independent copy");
<<< "source and copied tip red",brush.pixelAt(1,1,0),copy.pixelAt(1,1,0) >>>;
