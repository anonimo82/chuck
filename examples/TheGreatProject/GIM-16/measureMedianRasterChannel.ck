// GIM-16.06: sample the median of a regional red channel.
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
MediaAnalysis.percentile(samples,50.0)=>float median;
check(median==100.0,"verify the result");
<<< "result",median >>>;
