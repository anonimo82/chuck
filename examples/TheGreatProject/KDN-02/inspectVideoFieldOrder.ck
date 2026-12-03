// KDN-02.04: inspect Video Field Order.
// Arguments: input.mkv.
@import "../../../tools/multimedia/video/VideoTimeline.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoClip clip;
check(me.args()==1 && clip.load(me.arg(0)),"read the supplied video");
<<< "decoded scan mode",clip.scanMode() >>>;
