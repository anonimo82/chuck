@import "./MediaMixerRoute.ck";
@import "./MediaMixerStrip.ck";
@import "../audio/AudioWaveRecording.ck";

public class MediaTimelineMixer {
    MediaMixerStrip @ strips[0];
    MediaMixerRoute @ routes[0];

    // Roles: track, aux, subgroup, master, monitor.
    fun int add(int role) {
        if(role<0 || role>4 || strips.size()>=256) return -1;
        MediaMixerStrip strip;
        role=>strip.role;
        strips<<strip;
        return strips.size()-1;
    }

    fun MediaMixerStrip at(int index) {
        if(index<0 || index>=strips.size()) return null;
        return strips[index];
    }

    fun int reachable(int start, int end) {
        if(at(start)==null || at(end)==null) return 0;
        int visited[strips.size()], pending[0];
        pending<<start;
        1=>visited[start];
        for(0=>int i; i<pending.size(); i++) {
            if(pending[i]==end) return 1;
            for(auto route : routes) {
                if(route.from!=pending[i] || visited[route.to]) continue;
                1=>visited[route.to];
                pending<<route.to;
            }
        }
        return 0;
    }

    // Stage 0 is pre-fader and stage 1 is post-fader.
    fun int connect(int from, int sourceChannel, int to, int targetChannel, int stage, float gain) {
        if(at(from)==null || at(to)==null || sourceChannel<0 || sourceChannel>1 ||
           targetChannel<0 || targetChannel>1 || (stage!=0 && stage!=1) ||
           !(gain>=0.0 && gain<=16.0) || routes.size()>=4096 || reachable(to,from)) return -1;
        for(auto route : routes)
            if(route.from==from && route.to==to && route.sourceChannel==sourceChannel &&
               route.targetChannel==targetChannel && route.stage==stage) return -1;
        MediaMixerRoute route;
        from=>route.from;
        to=>route.to;
        sourceChannel=>route.sourceChannel;
        targetChannel=>route.targetChannel;
        stage=>route.stage;
        if(stage) route.patch(strips[from].post[sourceChannel],strips[to].input[targetChannel],gain);
        else route.patch(strips[from].pre[sourceChannel],strips[to].input[targetChannel],gain);
        routes<<route;
        return routes.size()-1;
    }

    fun int disconnect(int index) {
        if(index<0 || index>=routes.size()) return 0;
        routes[index].disconnect();
        routes.erase(index);
        return 1;
    }

    fun void refresh() {
        0=>int hasSolo;
        for(auto strip : strips)
            if(strip.role==0 && strip.solo) 1=>hasSolo;
        for(auto strip : strips)
            strip.refresh(!hasSolo || strip.role!=0 || strip.solo);
    }

    // Return a pre-processing, pre-fader or after-fader tap.
    fun UGen tap(int index, int channel, int stage) {
        at(index) @=> MediaMixerStrip strip;
        if(strip==null || channel<0 || channel>1 || stage<0 || stage>2) return null;
        if(stage==0) return strip.input[channel];
        if(stage==1) return strip.pre[channel];
        return strip.post[channel];
    }

    fun int capture(int index, int channel, int stage, int frames, AudioBuffer result) {
        tap(index,channel,stage) @=> UGen source;
        if(source==null || !strips[index].armed) return 0;
        return AudioWaveRecording.capture([source],now,frames,0.0,0,result);
    }
}
