// ARD-46.02: duplicate Independent Midi Region.
@import "../../../tools/multimedia/midi/MediaTimelineSession.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120.0),"create a MIDI sequence");
check(seq.addNote(0,0,120,0,60,90) && seq.addNote(0,240,120,1,64,90),"create two-channel material");
MediaTimelineSession session;
check(session.create(48000,2,480,120) && session.addMidi(seq)==0 && session.addTrack(0,1)==0 &&
      session.addRegion(0,0,0,0,360)==0,"place the MIDI region");
check(session.duplicateMidiRegion(0,0,400,1,-1)==1 && session.sequences[1].removeNote(0,0),"edit an independent copy");
<<< "original and copied notes",session.sequences[0].notes(0),session.sequences[1].notes(0) >>>;
