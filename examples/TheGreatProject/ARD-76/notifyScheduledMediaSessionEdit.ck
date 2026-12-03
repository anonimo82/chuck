// ARD-76.02: notify Scheduled Media Session Edit.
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
int seen;
fun void watch() { control.changed=>now; control.revision=>seen; }
spork ~ watch();
1::samp=>now;
check(control.schedule(now+4::samp,[[2,0,0,200]]),"schedule a region move");
1::samp=>now;
check(seen==2,"observe the committed revision");
<<< "notified revision",seen >>>;
