// KDN-04.05: read Video Container Tag.
// Arguments: input.mkv.
@import "../../../tools/multimedia/video/VideoTimeline.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoClip clip;
check(me.args()==1 && clip.load(me.arg(0)),"decode source clip");
<<< "container encoder",clip.fileTag("encoder") >>>;
