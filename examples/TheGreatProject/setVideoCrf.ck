// KDN-85.04: set Video Crf.
// Arguments: input.mkv:new.mp4.
@import "VideoIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2, "Supply the arguments listed in the header");

18 => int crf;
check(VideoIO.transcodeControlled(me.arg(0),me.arg(1),16,16,"h264",crf,0,2,0), "set quality by CRF");
<<< "H.264 CRF", crf >>>;
