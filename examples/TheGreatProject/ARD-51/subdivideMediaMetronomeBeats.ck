// ARD-51.03: subdivide Media Metronome Beats.
@import "../../../tools/multimedia/midi/MediaMusicalTime.ck";
@import "MidiFileIO";
@import "../../../tools/multimedia/midi/MediaMetronome.ck";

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
MediaMetronome click;
check(click.configure(2,0.9,0.6,0.3),"set two subdivisions per beat");
click.clicks(map,1,1) @=> vec2 schedule[];
<<< "beat and subdivision positions in seconds",schedule[0].x,schedule[1].x >>>;
