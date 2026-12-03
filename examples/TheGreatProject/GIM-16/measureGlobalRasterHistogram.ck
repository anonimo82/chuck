// GIM-16.01: count encoded luma values across the entire image.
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

float samples[6];
check(image.analysisSamples(0,0,3,2,4,0,samples),"sample global encoded luma");
int bins[2];
check(MediaAnalysis.histogram(samples,0.0,180.0,bins),"count luma samples below and above 90");
check(bins[0]==3 && bins[1]==3,"verify the result");
<<< "result",bins[0],bins[1] >>>;
