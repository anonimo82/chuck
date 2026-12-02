// KDN-85.02: choose Video Container.
// Arguments: input.mkv:new.webm.
@import "VideoIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2, "Supply the arguments listed in the header");

check(VideoIO.transcodeControlled(me.arg(0),me.arg(1),16,16,"vp9",0,160,2,0), "write WebM container");
<<< "WebM output", me.arg(1) >>>;
