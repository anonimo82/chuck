// GIM-12.01: fill the selected area with a uniform color.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(4,1),"create a raster canvas");
float coverage[4];
check(RasterIO.selectShape(4,1,1,0,2,1,0,coverage) &&
      image.paintSelection(coverage,12,100,200,1.0,0),"paint the middle two pixels");
check(image.pixelAt(1,0,2)==200 && image.pixelAt(0,0,3)==0,"keep paint within the selection");
<<< "blue inside and alpha outside",image.pixelAt(1,0,2),image.pixelAt(0,0,3) >>>;
