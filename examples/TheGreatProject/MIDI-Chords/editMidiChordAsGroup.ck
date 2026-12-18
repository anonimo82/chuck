// ARD-42.02: edit Midi Chord As Group.
@import "../../../tools/multimedia/midi/MediaMidiScale.ck";
@import "MidiFileIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120.0),"create a MIDI sequence");
check(seq.addNote(0,0,120,0,60,90) && seq.addNote(0,0,120,0,64,90),"add two pitches");
int note[5];
check(seq.setNotes(0,[0,12,100,0,61,72,1,12,100,0,65,80]),"move and transpose both notes together");
<<< "new ticks",seq.tickAt(0,1),seq.tickAt(0,2) >>>;
