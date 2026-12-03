// ARD-68.03: overlay Media Video Soundtracks.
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
AudioBuffer source, decoded;
float pcm[8000];
0.5=>pcm[2667];
check(source.importSamples(8000,1,pcm) && video.write(me.arg(1),source,0.5,dub,2667,0.5),
      "mix both sources at an explicit sample position");
check(video.bind(timeline,me.arg(1),0) && video.decodedAudio(0,decoded),"read the overlaid track");
<<< "mixed sample at onset",decoded.sampleAt(2667,0) >>>;
