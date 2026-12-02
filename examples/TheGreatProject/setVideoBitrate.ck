// KDN-85.05: set Video Bitrate.
// Arguments: input.mkv:new.webm.
@import "VideoIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2, "Supply the arguments listed in the header");

160 => int kilobitsPerSecond;
check(VideoIO.transcodeControlled(me.arg(0),me.arg(1),16,16,"vp9",0,kilobitsPerSecond,2,0), "set target bitrate");
<<< "target kilobits per second", kilobitsPerSecond >>>;
