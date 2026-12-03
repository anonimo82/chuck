// ARD-76.03: apply Atomic Media Session Batch.
// Arguments: .
@import "../../../tools/multimedia/midi/MediaTimelineControl.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==0,"supply the paths listed in the header");
MediaTimelineSession timeline;
MediaTimelineControl control;
AudioBuffer audio;
check(timeline.create(8000,1,480,120) && audio.importSamples(8000,1,[0.25,0.5,0.75,1.0]) &&
      timeline.addAudio(audio)==0 && control.bind(timeline) &&
      control.apply([[0,1,0],[1,0,0,0,100,4]]),"build track and region through the controller");
check(!control.apply([[2,0,0,200],[3,0,99]]),"reject an invalid second operation");
check(control.revision==1 && timeline.tracks[0].selected().at(0).start==100,"verify rollback of the first operation");
<<< "unchanged revision and start",control.revision,timeline.tracks[0].selected().at(0).start >>>;
