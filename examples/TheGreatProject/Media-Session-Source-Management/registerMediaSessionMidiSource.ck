// ARD-05.02: register Media Session Midi Source.
@import "../../../tools/multimedia/midi/MediaTimelineSession.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaTimelineSession session;
check(session.create(8000,2,480,120.0),"create session");
MidiSequence sequence;
check(sequence.create(480,120) && sequence.addNote(0,0,240,0,60,90) &&
      session.addMidi(sequence)==0,"add a MIDI source");
check(sequence.addNote(0,300,120,0,62,90),"modify the caller's sequence after registration");
<<< "independent registered note count",session.sequences[0].notes(0) >>>;
