// KDN-21.03: replace Video Soundtrack.
// Arguments: input.mkv:replacement.wav:new.mkv.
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
VideoAudio audio;
check(audio.load(me.arg(2),0),"read the replacement audio");
<<< "output audio frames",audio.frames() >>>;
