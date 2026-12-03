// GIM-12.13: combine radius and angle in a repeating gradient.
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
check(image.paintGradient(coverage,stops,[0.25,0.0,-0.5,0.0,0.25,-0.5],6,1,0,0,1.0,0),"paint the configured gradient");
check(image.pixelAt(3,2,0)!=image.pixelAt(2,3,0),"verify the sampled color pattern");
<<< "gradient sample values",image.pixelAt(3,2,0),image.pixelAt(2,3,0) >>>;
