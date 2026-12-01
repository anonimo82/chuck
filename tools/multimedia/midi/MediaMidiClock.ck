@import "./MediaMidiEndpoint.ck";
@import "./MediaMusicalTime.ck";

public class MediaMidiClock extends MediaMidiEndpoint {
    int running;
    int pulses;
    float bpm;
    time previous;
    int hasPrevious;

    fun int receive(MidiMsg message) {
        if(message==null) return 0;
        if(message.data1==0xfa) {
            0=>pulses;
            1=>running;
            0=>hasPrevious;
        } else if(message.data1==0xfb || message.data1==0xfc) {
            (message.data1==0xfb)=>running;
            0=>hasPrevious;
        } else if(message.data1==0xf2 && message.data2>=0 && message.data2<=127 &&
                  message.data3>=0 && message.data3<=127) {
            (message.data2+(message.data3<<7))*6=>pulses;
        } else if(message.data1==0xf8) {
            if(hasPrevious && now>previous) 60.0/(24*((now-previous)/second))=>bpm;
            now=>previous;
            1=>hasPrevious;
            if(running) pulses++;
        } else return 0;
        return 1;
    }

    fun static int sendStatus(MediaMidiEndpoint sink, int status, int low, int high) {
        if(sink==null) return 0;
        MidiMsg msg;
        status=>msg.data1;
        low=>msg.data2;
        high=>msg.data3;
        return sink.receive(msg);
    }

    fun static int play(MediaMusicalTime map, int beats, MediaMidiEndpoint sink) {
        if(map==null || sink==null || beats<1 || beats>4096 ||
           map.tickAtBeat(beats)<0) return 0;
        if(!sendStatus(sink,0xfa,0,0)) return 0;
        now=>time origin;
        for(0=>int pulse; pulse<beats*24; pulse++) {
            origin+map.secondsAt(map.tickAtBeat(pulse/24.0))::second=>time at;
            if(at>now) at=>now;
            if(!sendStatus(sink,0xf8,0,0)) {
                sendStatus(sink,0xfc,0,0);
                return 0;
            }
        }
        origin+map.secondsAt(map.tickAtBeat(beats))::second=>time end;
        if(end>now) end=>now;
        return sendStatus(sink,0xfc,0,0);
    }
}
