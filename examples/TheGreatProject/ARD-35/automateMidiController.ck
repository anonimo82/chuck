// ARD-35.01: automate Midi Controller.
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
check(lane.write(0,64,"step") && lane.emit(0,endpoint,0xb2,7),"emit CC 7 on channel 3");
