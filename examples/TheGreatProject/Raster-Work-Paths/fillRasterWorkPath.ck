// GIM-07.14: fill a path into a raster buffer.
@import "VectorIO";
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage pathImage;
check(pathImage.create(8,8),"create the path canvas");
check(pathImage.addPath("M 1 1 L 7 1 L 7 7 L 1 7 Z",0xc05030,1.0),"create the path geometry");

int pixels[256];
RasterImage canvas;
check(pathImage.setShapeFill(0,0x2040c0,1.0) && pathImage.exportPixels(8,8,pixels) &&
      canvas.importPixels(8,8,pixels),"rasterize the filled shape");
check(canvas.pixelAt(4,4,2)==192 && canvas.pixelAt(0,0,3)==0,"paint the interior only");
<<< "interior blue and outside alpha",canvas.pixelAt(4,4,2),canvas.pixelAt(0,0,3) >>>;
