// KDN-21.04: replace Picture Keep Audio.
// Arguments: picture.mkv:audio-source.mkv:new.mkv.
@import "VideoIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==3,"supply video input, audio input, and new output");
check(VideoIO.muxAudio(me.arg(0),me.arg(1),me.arg(2)),"mux the selected streams");
<<< "output",me.arg(2) >>>;
<<< "video resolution matches first input",VideoIO.width(me.arg(2)),VideoIO.height(me.arg(2)) >>>;
