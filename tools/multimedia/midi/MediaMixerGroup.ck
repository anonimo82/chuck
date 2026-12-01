@import "./MediaMixerStrip.ck";

public class MediaMixerGroup {
    MediaMixerStrip @ members[0];

    fun int add(MediaMixerStrip strip) {
        if(strip==null || members.size()>=256) return 0;
        for(auto member : members) if(member==strip) return 0;
        members<<strip;
        return 1;
    }

    fun int configure(float gain, int mute, int solo, int record) {
        if(!(gain>=0.0 && gain<=16.0) ||
           (mute!=0 && mute!=1) || (solo!=0 && solo!=1) ||
           (record!=0 && record!=1)) return 0;
        for(auto member : members) {
            gain=>member.vca;
            mute=>member.muted;
            solo=>member.solo;
            record=>member.armed;
        }
        return 1;
    }
}
