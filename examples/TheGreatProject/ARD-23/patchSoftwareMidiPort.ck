// ARD-23.01: patch Software Midi Port.
@import "../../../tools/multimedia/midi/MediaMidiPatch.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

class PrintPort extends MediaMidiEndpoint {
    fun int receive(MidiMsg message) {
        <<< "routed note pitch",message.data2 >>>;
        return 1;
    }
}
MediaMidiPatch patch;
PrintPort port;
MidiMsg note;
0x90=>note.data1;
64=>note.data2;
90=>note.data3;
check(patch.connect(7,port)==0 && patch.dispatch(7,note)==1,"deliver to software MIDI port");
