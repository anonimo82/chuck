// ARD-44.01: choose Midi Scale Notes.
@import "../../../tools/multimedia/midi/MediaMidiScale.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaMidiScale scale;
check(scale.configure(0,0xab5),"configure C major");
<<< "C sharp inside scale and nearest pitch",scale.includes(61),scale.nearest(61) >>>;
