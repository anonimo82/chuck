// KDN-86.03: set Video Encoder Threads.
// Arguments: input.mkv:new.mp4.
@import "VideoIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2, "Supply the arguments listed in the header");

2 => int threads;
check(VideoIO.transcodeControlled(me.arg(0),me.arg(1),16,16,"h264",22,0,threads,0), "set CPU thread count");
<<< "requested encoder threads", threads >>>;
