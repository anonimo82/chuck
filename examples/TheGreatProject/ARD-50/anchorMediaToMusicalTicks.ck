// ARD-50.02: anchor Media To Musical Ticks.
@import "../../../tools/multimedia/midi/MediaMusicalTime.ck";
@import "MidiFileIO";
@import "../../../tools/multimedia/midi/MediaTimeAnchor.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120.0),"create a MIDI sequence");
check(seq.addTempo(480,60.0),"slow down after the first beat");
MediaMusicalTime map;
check(map.load(seq),"load tempo map");
MediaTimeAnchor anchor;
MidiSequence faster;
check(faster.create(480,120),"build a replacement tempo map");
check(anchor.set(960,1),"pin the point to tick 960");
<<< "old seconds",anchor.secondsAt(map) >>>;
check(map.load(faster),"change tempo map");
<<< "new seconds and retained tick",anchor.secondsAt(map),anchor.tickAt(map) >>>;
