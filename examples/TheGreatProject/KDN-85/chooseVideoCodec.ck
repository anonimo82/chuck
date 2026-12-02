// KDN-85.01: choose Video Codec.
// Arguments: input.mkv:new.mp4.
@import "VideoIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2, "Supply the arguments listed in the header");

check(VideoIO.transcodeControlled(me.arg(0),me.arg(1),16,16,"h264",22,0,2,0), "encode H.264");
<<< "selected codec", "H.264" >>>;
