@import "./MediaTimelineMixer.ck";

public class MediaMixerScene {
    MediaTimelineMixer @ mixer;
    MediaMixerStrip @ strips[0];
    MediaMixerRoute @ routes[0];
    vec4 stripLevels[0];
    vec4 stripFlags[0];
    float sends[0];

    fun int capture(MediaTimelineMixer source) {
        if(source == null) return 0;
        source @=> mixer;
        strips.clear();
        routes.clear();
        stripLevels.clear();
        stripFlags.clear();
        sends.clear();
        for(auto strip : source.strips) {
            strips << strip;
            stripLevels << @(strip.gain, strip.vca, strip.position, strip.width);
            stripFlags << @(strip.mono, strip.muted, strip.solo, strip.armed);
        }
        for(auto route : source.routes) {
            routes << route;
            sends << route.send.gain();
        }
        return 1;
    }

    fun int recall(MediaTimelineMixer target) {
        if(target == null || target != mixer ||
           target.strips.size() != strips.size() || target.routes.size() != routes.size()) return 0;
        for(0 => int i; i < strips.size(); i++)
            if(target.strips[i] != strips[i]) return 0;
        for(0 => int i; i < routes.size(); i++)
            if(target.routes[i] != routes[i]) return 0;
        for(0 => int i; i < strips.size(); i++) {
            stripLevels[i] => vec4 levels;
            stripFlags[i] => vec4 flags;
            strips[i] @=> MediaMixerStrip strip;
            levels.x => strip.gain;
            levels.y => strip.vca;
            strip.spatial(flags.x $ int, levels.z, levels.w);
            flags.y $ int => strip.muted;
            flags.z $ int => strip.solo;
            flags.w $ int => strip.armed;
        }
        for(0 => int i; i < routes.size(); i++) sends[i] => routes[i].send.gain;
        target.refresh();
        return 1;
    }
}
