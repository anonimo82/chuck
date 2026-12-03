// GIM-14.05: convert encoded RGB to hue saturation and lightness.
@import "MediaAnalysis";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float converted[3];
check(MediaColor.convertColor(0,3,[0.0,0.5,0.0],converted),"convert the three color components");
check(converted[0]==120 && converted[1]==1 && converted[2]==0.25,"verify the result");
<<< "result",converted[0],converted[1],converted[2] >>>;
