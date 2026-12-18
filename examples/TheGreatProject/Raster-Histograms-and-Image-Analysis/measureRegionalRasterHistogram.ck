// GIM-16.03: compute a histogram for a rectangle within the image.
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
float samples[4];
check(image.analysisSamples(1,0,2,2,0,0,samples),"read raw red samples from the right two columns");
int bins[2];
check(MediaAnalysis.histogram(samples,0.0,200.0,bins),"count two bins for the selected rectangle");
check(bins[0]==2 && bins[1]==2,"verify the result");
<<< "result",bins[0],bins[1] >>>;
