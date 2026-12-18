// ARD-46.03: isolate Midi Channel From Region.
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
check(session.duplicateMidiRegion(0,0,400,1,1)==1,"retain only channel two");
int note[5];
check(session.sequences[1].noteData(0,0,note),"read the isolated note");
<<< "channel index and note count",note[2],session.sequences[1].notes(0) >>>;
