// GIM-14.09: decode perceptual sRGB values into linear light.
@import "MediaAnalysis";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float converted[3];
check(MediaColor.convertColor(0,1,[0.5,0.5,0.5],converted),"convert the three color components");
check(converted[0]>0.21 && converted[0]<0.22,"verify the result");
<<< "result",converted[0],converted[1],converted[2] >>>;
