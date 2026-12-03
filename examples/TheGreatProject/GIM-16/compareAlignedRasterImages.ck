// GIM-16.12: compare aligned images through a pair of regional channels.
@import "RasterIO";
@import "MediaAnalysis";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,2,[10,20,30,255,40,50,60,255,70,80,90,255,100,110,120,255,130,140,150,255,160,170,180,255]),"prepare a two-row RGB image");

RasterImage altered;
check(altered.copyFrom(image,0) && altered.setPixel(1,0,50,50,60,255),"change one red sample by ten");
float original[6],modified[6],metrics[2];
check(image.analysisSamples(0,0,3,2,0,0,original) &&
      altered.analysisSamples(0,0,3,2,0,0,modified),"extract matching red channels");
check(MediaAnalysis.compare(original,modified,metrics),"compute mean absolute and squared errors");
check(Math.fabs(metrics[0]-10.0/6)<0.00001 && Math.fabs(metrics[1]-100.0/6)<0.00001,"verify the result");
<<< "result",metrics[0],metrics[1] >>>;
