// ARD-35.02: automate Midi Pitch Bend.
@import "../../../tools/multimedia/midi/MediaAutomationLane.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

class PrintPort extends MediaMidiEndpoint {
    fun int receive(MidiMsg message) {
        <<< "status and data bytes",message.data1,message.data2,message.data3 >>>;
        return 1;
    }
}
PrintPort endpoint;
MediaAutomationLane lane;
check(lane.write(0,8193,"step") && lane.emit(0,endpoint,0xe2,0),"split the 14-bit bend into MIDI bytes");
