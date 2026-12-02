// ARD-09.02: place Media Midi Region.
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
check(session.addTrack(0,1)==0 && session.addRegion(0,0,0,100,240)==0,"place MIDI at tick 100");
<<< "MIDI position and length in ticks",session.tracks[0].selected().at(0).start,session.tracks[0].selected().at(0).length >>>;
