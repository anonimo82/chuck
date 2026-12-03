// KDN-46.01: convert Video Color Components.
@import "../../../tools/multimedia/video/VideoFrameEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float converted[3];
check(MediaColor.convertColor(0,2,[1.0,0.0,0.0],converted),"convert RGB components to HSV");
<<< "H S V",converted[0],converted[1],converted[2] >>>;
