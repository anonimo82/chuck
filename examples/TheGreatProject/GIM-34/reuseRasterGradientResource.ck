// GIM-34.02: reuse one ramp on canvases with different mappings.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage horizontal,vertical;
float coverage[9];
check(horizontal.create(3,3) && vertical.create(3,3) &&
      RasterIO.fillSelection(3,3,1.0,coverage),"create two gradient canvases");
[0.0,1.0,0.0,0.0,1.0,1.0,0.0,0.0,1.0,1.0] @=> float stops[];
check(horizontal.paintGradient(coverage,stops,[0.5,0.0,0.0,0.0,0.5,0.0],0,0,0,0,1.0,0) &&
      vertical.paintGradient(coverage,stops,[0.0,0.5,0.0,0.5,0.0,0.0],0,0,0,0,1.0,0),"reuse the same stops with two coordinate fields");
check(horizontal.pixelAt(2,0,2)==255 && vertical.pixelAt(0,2,2)==255,"reorient the reusable ramp");
<<< "blue at both alternate endpoints",horizontal.pixelAt(2,0,2),vertical.pixelAt(0,2,2) >>>;
