// ARD-68.01: replace Media Video Audio Stream.
// Arguments: picture.mkv:input.wav:new.mkv.
@import "../../../tools/multimedia/midi/MediaTimelineVideo.ck";
@import "../../../tools/multimedia/audio/AudioWaveAudit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==3,"supply the paths listed in the header");

check(VideoIO.muxAudio(me.arg(0),me.arg(1),me.arg(2)),"mux a replacement audio stream");
<<< "audio stream count",VideoIO.audioTracks(me.arg(2)) >>>;
