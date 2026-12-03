// ARD-65.01: bind Video To Media Session.
// Arguments: picture.mkv.
@import "../../../tools/multimedia/midi/MediaTimelineVideo.ck";
@import "../../../tools/multimedia/audio/AudioWaveAudit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply the paths listed in the header");

MediaTimelineSession timeline;
check(timeline.create(8000,1,480,120),"build a timeline at 8 kHz");
MediaTimelineVideo video;
check(video.bind(timeline,me.arg(0),400),"bind the picture at session sample 400");
<<< "session sample at half a second into the clip",video.sampleAt(0.5) >>>;
