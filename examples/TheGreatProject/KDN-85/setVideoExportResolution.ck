// KDN-85.03: set Video Export Resolution.
// Arguments: input.mkv:new.mp4.
@import "VideoIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2, "Supply the arguments listed in the header");

check(VideoIO.transcodeControlled(me.arg(0),me.arg(1),8,8,"h264",22,0,2,0), "transcode at 8 x 8");
<<< "width and height", VideoIO.width(me.arg(1)), VideoIO.height(me.arg(1)) >>>;
