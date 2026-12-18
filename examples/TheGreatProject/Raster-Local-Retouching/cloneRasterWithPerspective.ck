// GIM-13.03: clone through a projective destination-to-source map.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
RasterImage donor;
check(donor.create(5,3) && donor.setPixel(2,1,255,0,0,255),"place a red pixel on the donor");
float coverage[15];
check(RasterIO.fillSelection(5,3,1.0,coverage),"select the entire destination");
check(image.create(5,3) && image.cloneSelection(donor,coverage,[1.0,0.0,0.5,0.0,1.0,0.0,-0.25,0.0,1.0],
      1.0,0,0,0),"clone through the inverse homography");
check(image.pixelAt(1,1,0)==255 && image.pixelAt(2,1,3)==0,"find the marker at its projected position");
<<< "red at the perspective-cloned position",image.pixelAt(1,1,0) >>>;
