// KDN-13.01: move Linked Video And Audio.
@import "../../../tools/multimedia/video/VideoTimelineEdit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoTimeline timeline;
RasterImage image;
check(timeline.create(16,8,24,1,1,1,0) && timeline.addTrack()==0 &&
      image.create(16,8) && image.fill(255,0,0,255) && timeline.still(image,40)==0,"build timeline and source");
check(timeline.place(0,0,3,0,10)==0,"place ten source frames");
AudioBuffer audio;
check(audio.importSamples(48000,1,[0.25,0.5]) && timeline.sound.addAudio(audio)==0 &&
      timeline.addAudioTrack(1)==0 && timeline.sound.addRegion(0,0,0,0,2)>=0,"add audio region");
check(VideoTimelineEdit.link(timeline,0,0,0,0,8) && VideoTimelineEdit.moveLinked(timeline,8,2),
      "move linked regions together");
<<< "video frame and audio sample",timeline.tracks[0].at(0).start,timeline.sound.tracks[0].selected().at(0).start >>>;
