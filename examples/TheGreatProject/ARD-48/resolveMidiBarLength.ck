// ARD-48.03: resolve Midi Bar Length.
@import "../../../tools/multimedia/midi/MediaMusicalTime.ck";
@import "MidiFileIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120.0),"create a MIDI sequence");
check(seq.addEvent(0,0,[0xff,0x58,4,4,2,24,8]) &&
      seq.addEvent(0,1920,[0xff,0x58,4,3,3,24,8]),"change 4/4 to 3/8 after one bar");
MediaMusicalTime map;
check(map.load(seq),"load conductor track");
<<< "4/4 bar length and 3/8 bar length",map.tickAtBar(1,0),map.tickAtBar(2,0)-map.tickAtBar(1,0) >>>;
