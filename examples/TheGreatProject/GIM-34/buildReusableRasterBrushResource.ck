// GIM-34.01: reuse an ink tip on multiple raster images.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage brush,left,right;
check(brush.createInkTip(5,3,200,40,30,0) && left.create(8,8) && right.create(8,8),"prepare a reusable ink-tip resource");
check(left.brushStroke(brush,[2.0,2.0],1,0,1,1,0,0) &&
      right.brushStroke(brush,[5.0,5.0],1,0,1,1,0,0),"stamp the same brush onto independent images");
check(left.pixelAt(2,2,0)==200 && right.pixelAt(5,5,0)==200,"reuse the same pigment");
<<< "tip width and both stamped red values",brush.width(),left.pixelAt(2,2,0),right.pixelAt(5,5,0) >>>;
