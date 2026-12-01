@import "./MediaTimelineMixer.ck";

public class MediaMixerListen {
    UGen @ source;
    UGen @ destination;
    Gain link;

    // Route just the selected tap to an independent monitor output.
    fun int select(MediaTimelineMixer mixer, int index, int channel, int afterFader, UGen sink) {
        if(mixer==null || sink==null || (afterFader!=0 && afterFader!=1)) return 0;
        mixer.tap(index,channel,1+afterFader) @=> UGen tap;
        if(tap==null || tap==sink) return 0;
        clear();
        tap @=> source;
        sink @=> destination;
        source=>link=>destination;
        return 1;
    }

    fun void clear() {
        if(source!=null) source =< link;
        if(destination!=null) link =< destination;
        null @=> source;
        null @=> destination;
    }
}
