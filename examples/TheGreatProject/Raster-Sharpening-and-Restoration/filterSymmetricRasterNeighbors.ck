// GIM-18.09: smooth an isolated pixel with the symmetric nearest-neighbor filter.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[40,40,40,255,200,200,200,255,70,70,70,255]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(3,1,1.0,coverage), "select the canvas");
check(image.filterDetail(coverage,2,1,1.0), "filter symmetric neighbor pairs");
check(image.pixelAt(1,0,0)<200 && image.pixelAt(1,0,3)==255, "filtered center intensity and alpha");
<<< "filtered center intensity and alpha", image.pixelAt(1,0,0),image.pixelAt(1,0,3) >>>;
