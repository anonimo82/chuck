// KDN-21.02: remux Video With Separate Audio.
// Arguments: input.mkv:input.wav:new.mkv.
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
