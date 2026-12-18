// GIM-16.11: sample an average color from a rectangle.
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
float green[4],blue[4],stats[4];
float mean[3];
check(image.analysisSamples(1,0,2,2,1,0,green) &&
      image.analysisSamples(1,0,2,2,2,0,blue),"extract green and blue alongside red");
check(MediaAnalysis.summary(samples,0,stats),"average red");
stats[0]=>mean[0];
check(MediaAnalysis.summary(green,0,stats),"average green");
stats[0]=>mean[1];
check(MediaAnalysis.summary(blue,0,stats),"average blue");
stats[0]=>mean[2];
check(mean[0]==100 && mean[1]==110 && mean[2]==120,"verify the result");
<<< "result",mean[0],mean[1],mean[2] >>>;
