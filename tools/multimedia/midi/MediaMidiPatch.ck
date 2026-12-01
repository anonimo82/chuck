@import "./MediaMidiEndpoint.ck";

public class MediaMidiPatch {
    int sources[0];
    MediaMidiEndpoint @ endpoints[0];

    fun int connect(int source, MediaMidiEndpoint endpoint) {
        if(source<0 || source>65535 || endpoint==null || sources.size()>=4096) return -1;
        for(0=>int i; i<sources.size(); i++)
            if(sources[i]==source && endpoints[i]==endpoint) return -1;
        sources<<source;
        endpoints<<endpoint;
        return sources.size()-1;
    }

    fun int disconnect(int index) {
        if(index<0 || index>=sources.size()) return 0;
        sources.erase(index);
        endpoints.erase(index);
        return 1;
    }

    fun int dispatch(int source, MidiMsg message) {
        if(message==null) return 0;
        0=>int sent;
        for(0=>int i; i<sources.size(); i++)
            if(sources[i]==source) {
                MidiMsg copy;
                message.data1=>copy.data1;
                message.data2=>copy.data2;
                message.data3=>copy.data3;
                endpoints[i].receive(copy) +=> sent;
            }
        return sent;
    }

    fun int poll(int source, MidiIn input) {
        if(input==null) return 0;
        MidiMsg message;
        0=>int sent;
        for(0=>int i; i<4096 && input.recv(message); i++)
            dispatch(source,message) +=> sent;
        return sent;
    }
}
