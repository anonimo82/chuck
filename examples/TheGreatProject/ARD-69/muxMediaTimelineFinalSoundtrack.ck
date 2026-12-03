// ARD-69.01: mux Media Timeline Final Soundtrack.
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

MediaTimelineSession timeline;
check(timeline.create(8000,1,480,120),"build a timeline at 8 kHz");

MediaTimelineVideo video;
check(video.bind(timeline,me.arg(0),0) && video.muxFinal(me.arg(1),me.arg(2)),"attach the final audio stream");
<<< "written tracks",VideoIO.audioTracks(me.arg(2)) >>>;
