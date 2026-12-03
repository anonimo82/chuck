// ARD-56.02: launch Clip On Next Bar.
@import "../../../tools/multimedia/midi/MediaClipLauncher.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
MediaMusicalTime map;
check(seq.create(480,120.0) && seq.addNote(0,0,480,0,60,90) && map.load(seq),"create a 120 BPM map");
<<< "next bar tick",MediaClipLauncher.launchTick(map,0.1,2,1) >>>;
