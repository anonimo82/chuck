// ARD-03.02: restore Media Session Snapshot.
@import "../../../tools/multimedia/midi/MediaTimelineSession.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaTimelineSession session;
check(session.create(8000,2,480,120.0),"create session");
AudioBuffer audio;
check(audio.importSamples(8000,1,[0.25,0.5,0.75,1.0,0.25,0.5,0.75,1.0]) &&
      session.addAudio(audio)==0,"add a mono source");
session.duplicate() @=> MediaTimelineSession snapshot;
check(snapshot!=null && session.audio[0].setSample(0,0,0.0) && session.restore(snapshot),"restore an earlier state");
<<< "restored first sample",session.audio[0].sampleAt(0,0) >>>;
