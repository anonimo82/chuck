// KDN-09.02: reorder Video Timeline Audio Tracks.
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
check(timeline.addAudioTrack(1)==0 && timeline.addAudioTrack(2)==1 &&
      timeline.moveAudioTrack(1,0),"move the stereo track first");
<<< "channels in first track",timeline.sound.tracks[0].channels >>>;
