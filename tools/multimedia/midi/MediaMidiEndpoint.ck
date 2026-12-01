public class MediaMidiEndpoint {
    MidiOut @ port;

    // Override for a software endpoint.
    fun int receive(MidiMsg message) {
        if(port==null || message==null) return 0;
        port.send(message);
        return 1;
    }
}
