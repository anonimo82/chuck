// GIM-15.06: apply a sampled quadratic tone curve.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[128,128,128,255]),"prepare a middle-gray pixel");
float table[256];
for(0=>int i;i<table.size();i++) Math.pow(i/255.0,2.0)=>table[i];
check(image.applyColorLUT([1.0],table),"map each channel through the sampled curve");
check(image.pixelAt(0,0,0)==64,"verify the result");
<<< "result",image.pixelAt(0,0,0) >>>;
