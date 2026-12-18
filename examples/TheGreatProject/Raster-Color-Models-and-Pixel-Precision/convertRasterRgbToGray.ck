// GIM-14.02: convert encoded red to encoded grayscale.
@import "MediaAnalysis";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float converted[3];
check(MediaColor.convertColor(0,6,[1.0,0.0,0.0],converted),"convert the three color components");
check(converted[0]>0.49 && converted[0]<0.51 && converted[0]==converted[1] && converted[1]==converted[2],"verify the result");
<<< "result",converted[0],converted[1],converted[2] >>>;
