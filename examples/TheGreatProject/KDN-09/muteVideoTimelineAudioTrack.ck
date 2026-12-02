// KDN-09.03: mute Video Timeline Audio Track.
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
check(timeline.addAudioTrack(1)==0 && timeline.addAudioTrack(1)==1 &&
      timeline.sound.addRegion(0,0,0,0,2)>=0 && timeline.sound.addRegion(1,0,0,0,2)>=0,"place audio on two tracks");
check(timeline.audioState(0,1,0) && timeline.mixAudio([0,1],mixed),"mix with the first track muted");
<<< "mixed sample",mixed.valueAt(1,0) >>>;
