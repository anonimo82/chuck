@import "./MediaMusicalTime.ck";

public class MediaMetronome {
    1=>int subdivisions;
    1.0=>float accent;
    0.6=>float beatGain;
    0.3=>float subdivisionGain;

    fun int configure(int divisions, float downbeat, float beat, float subdivision) {
        if(divisions<1 || divisions>32 || !(downbeat>=0 && downbeat<=1 &&
           beat>=0 && beat<=1 && subdivision>=0 && subdivision<=1)) return 0;
        divisions=>subdivisions;
        downbeat=>accent;
        beat=>beatGain;
        subdivision=>subdivisionGain;
        return 1;
    }

    // Return (seconds, level) pairs for a bounded, half-open bar range.
    fun vec2[] clicks(MediaMusicalTime map, int firstBar, int bars) {
        vec2 result[0];
        if(map==null || firstBar<0 || firstBar>268435455 || bars<1 || bars>1024 ||
           subdivisions<1 || subdivisions>32) return result;
        for(firstBar=>int bar; bar<firstBar+bars; bar++) {
            map.tickAtBar(bar,0)=>float firstTick;
            if(firstTick<0) break;
            map.meters[map.indexAtTick(firstTick)].z $ int=>int beats;
            for(0=>int step; step<beats*subdivisions; step++) {
                map.tickAtBar(bar,step $ float/subdivisions)=>float tick;
                if(tick<0) break;
                if(result.size()>=65536) {
                    result.clear();
                    return result;
                }
                subdivisionGain=>float level;
                if(step==0) accent=>level;
                else if(step%subdivisions==0) beatGain=>level;
                result << @(map.secondsAt(tick),level);
            }
        }
        return result;
    }

    // Run in a shred, aligning each impulse to absolute time from the first bar.
    fun int play(MediaMusicalTime map, int firstBar, int bars, UGen target) {
        if(target==null) return 0;
        clicks(map,firstBar,bars) @=> vec2 schedule[];
        if(!schedule.size()) return 0;
        now=>time start;
        Impulse pulse=>target;
        for(auto click : schedule) {
            start+(click.x-schedule[0].x)::second=>time at;
            if(at>now) at=>now;
            click.y=>pulse.next;
            samp=>now;
        }
        pulse =< target;
        return 1;
    }
}
