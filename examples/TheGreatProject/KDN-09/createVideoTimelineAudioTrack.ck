// KDN-09.01: create Video Timeline Audio Track.
@import "../../../tools/multimedia/video/VideoTimeline.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoTimeline timeline;
check(timeline.create(16,8,24,1,1,1,0),"create video timeline");
AudioBuffer audio, mixed;
check(audio.importSamples(48000,1,[0.25,0.5]) && timeline.sound.addAudio(audio)==0,"register mono audio");
check(timeline.addAudioTrack(1)==0,"add a mono audio track");
<<< "audio track count",timeline.sound.tracks.size() >>>;
