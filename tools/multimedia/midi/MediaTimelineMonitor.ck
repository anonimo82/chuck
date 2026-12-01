@import "../audio/AudioWavePlayback.ck";

public class MediaTimelineMonitor {
    UGen @ routed;
    UGen @ output;
    Gain link;

    // Select a dry source or an already processed signal without changing their other routes.
    fun int select(UGen input, UGen processed, UGen sink, int wet) {
        if(input==null || sink==null || (wet!=0 && wet!=1) || (wet && processed==null)) return 0;
        clear();
        if(wet) processed @=> routed;
        else input @=> routed;
        sink @=> output;
        routed => link => output;
        return 1;
    }

    fun void clear() {
        if(routed!=null) routed =< link;
        if(output!=null) link =< output;
        null @=> routed;
        null @=> output;
    }

    fun int playback(AudioBuffer take, int first, int frames, int channel, UGen sink) {
        return AudioWavePlayback.play(take,first,frames,1.0,1,channel,[sink]);
    }
}
