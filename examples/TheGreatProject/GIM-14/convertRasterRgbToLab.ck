// GIM-14.06: convert encoded red to D65 Lab.
@import "MediaAnalysis";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float converted[3];
check(MediaColor.convertColor(0,4,[1.0,0.0,0.0],converted),"convert the three color components");
check(converted[0]>53 && converted[0]<54 && converted[1]>80,"verify the result");
<<< "result",converted[0],converted[1],converted[2] >>>;
