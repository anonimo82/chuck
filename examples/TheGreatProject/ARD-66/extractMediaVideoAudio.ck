// ARD-66.01: extract Media Video Audio.
// Arguments: input.mkv:new.wav.
@import "../../../tools/multimedia/midi/MediaTimelineVideo.ck";
@import "../../../tools/multimedia/audio/AudioWaveAudit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2,"supply the paths listed in the header");

check(VideoIO.extractAudio(me.arg(0),me.arg(1),0),"extract stream zero as PCM WAV");
AudioBuffer audio;
check(audio.load(me.arg(1)),"read extracted samples");
<<< "extracted frames and rate",audio.frames(),audio.sampleRate() >>>;
