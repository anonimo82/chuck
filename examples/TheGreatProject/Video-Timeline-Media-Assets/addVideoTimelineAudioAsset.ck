// KDN-03.02: add Video Timeline Audio Asset.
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
<<< "imported audio frames",timeline.sound.audio[0].frames() >>>;
