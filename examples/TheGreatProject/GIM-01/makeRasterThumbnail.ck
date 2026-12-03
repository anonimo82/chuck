// GIM-01.11: make an aspect-preserving thumbnail.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
RasterImage thumbnail;
check(image.create(8,4) && image.fill(200,50,25,255),"fill a wide canvas");
check(image.thumbnail(thumbnail,4,4,1,0) && thumbnail.width()==4 && thumbnail.height()==2,
      "fit within the requested dimensions using bilinear sampling");
<<< "thumbnail width and height",thumbnail.width(),thumbnail.height() >>>;
