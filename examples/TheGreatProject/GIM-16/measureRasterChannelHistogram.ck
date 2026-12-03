// GIM-16.02: measure the green channel histogram.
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
check(image.analysisSamples(0,0,3,2,1,0,samples),"sample the green channel");
int bins[2];
check(MediaAnalysis.histogram(samples,0.0,260.0,bins),"bin green around a split at 130");
check(bins[0]==4 && bins[1]==2,"verify the result");
<<< "result",bins[0],bins[1] >>>;
