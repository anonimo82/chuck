// GIM-12.18: compare sRGB and linear-light color interpolation.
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

RasterImage light;
check(light.create(5,5),"create the linear-light comparison canvas");
[0.0,0.0,0.0,0.0,1.0,1.0,1.0,1.0,1.0,1.0] @=> float stops[];
[0.25,0.0,0.0,0.0,0.25,0.0] @=> float field[];
check(image.paintGradient(coverage,stops,field,0,0,0,0,1.0,0) &&
      light.paintGradient(coverage,stops,field,0,0,0,2,1.0,0),"paint the same ramp using two interpolation modes");
check(image.pixelAt(2,0,0)==128 && light.pixelAt(2,0,0)>180,"observe the brighter linear-light midpoint");
<<< "sRGB and linear-light midpoint bytes",image.pixelAt(2,0,0),light.pixelAt(2,0,0) >>>;
