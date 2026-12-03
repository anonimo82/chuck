// GIM-16.09: compute the percentage of regional red values within an interval.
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
MediaAnalysis.countRange(samples,40.0,70.0)*100.0/samples.size()=>float percent;
check(percent==50.0,"verify the result");
<<< "result",percent >>>;
