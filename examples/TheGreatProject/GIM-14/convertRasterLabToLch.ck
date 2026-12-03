// GIM-14.07: convert Lab chromatic axes to chroma and hue.
@import "MediaAnalysis";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float converted[3];
check(MediaColor.convertColor(4,5,[50.0,3.0,4.0],converted),"convert the three color components");
check(converted[0]==50 && converted[1]==5 && converted[2]>53,"verify the result");
<<< "result",converted[0],converted[1],converted[2] >>>;
