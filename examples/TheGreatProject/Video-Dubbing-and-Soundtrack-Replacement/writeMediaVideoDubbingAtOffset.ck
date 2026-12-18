// ARD-68.02: write Media Video Dubbing At Offset.
// Arguments: picture.mkv:new.mkv.
@import "../../../tools/multimedia/midi/MediaTimelineVideo.ck";
@import "../../../tools/multimedia/audio/AudioWaveAudit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2,"supply the paths listed in the header");

MediaTimelineSession timeline;
check(timeline.create(8000,1,480,120),"build a timeline at 8 kHz");
MediaTimelineVideo video;
AudioBuffer dub;
check(video.bind(timeline,me.arg(0),0) && dub.importSamples(8000,1,[0.25,0.25,0.25]),"prepare picture and dubbing");
check(video.write(me.arg(1),null,0,dub,2667,1),"start dubbing at sample 2667");
AudioBuffer decoded;
check(video.bind(timeline,me.arg(1),0) && video.decodedAudio(0,decoded),"read the dubbed audio");
<<< "before and at dub onset",decoded.sampleAt(2666,0),decoded.sampleAt(2667,0) >>>;
