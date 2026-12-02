// GIM-12.17: insert a green stop into a red-to-blue ramp.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(5,5),"create the gradient canvas");
float coverage[25];
check(RasterIO.fillSelection(5,5,1.0,coverage),"select the entire destination");

[0.0,1.0,0.0,0.0,1.0,0.5,0.0,1.0,0.0,1.0,1.0,0.0,0.0,1.0,1.0] @=> float stops[];
check(image.paintGradient(coverage,stops,[0.25,0.0,0.0,0.0,0.25,0.0],0,0,0,0,1.0,0),"paint three color stops");
check(image.pixelAt(0,0,0)==255 && image.pixelAt(2,0,1)==255 && image.pixelAt(4,0,2)==255,
      "sample all three stops");
<<< "red, green and blue at their stops",image.pixelAt(0,0,0),image.pixelAt(2,0,1),image.pixelAt(4,0,2) >>>;
