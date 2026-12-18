// GIM-12.08: mirror a gradient about the center axis.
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
[0.0,1.0,0.0,0.0,1.0,1.0,0.0,0.0,1.0,1.0] @=> float stops[];
check(image.paintGradient(coverage,stops,[0.5,0.0,-1.0,0.0,0.5,-1.0],1,0,0,0,1.0,0),"paint the configured gradient");
check(image.pixelAt(0,2,2)==255 && image.pixelAt(2,2,0)==255 && image.pixelAt(4,2,2)==255,"verify the sampled color pattern");
<<< "gradient sample values",image.pixelAt(0,2,2),image.pixelAt(2,2,0),image.pixelAt(4,2,2) >>>;
