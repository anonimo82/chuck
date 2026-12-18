// KDN-21.01: extract Timeline Audio From Video.
// Arguments: input.mkv:new.wav.
@import "VideoIO";
@import "AudioIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2,"supply the source clip and a new WAV path");
check(VideoIO.extractAudio(me.arg(0),me.arg(1),0),"extract audio stream zero");
AudioBuffer audio;
check(audio.load(me.arg(1)),"read extracted PCM");
<<< "extracted frames",audio.frames() >>>;
