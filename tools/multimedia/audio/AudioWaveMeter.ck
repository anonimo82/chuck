@import "AudioIO";

public class AudioWaveMeter {
    float peakHold;
    float vu;
    float ppm;
    float remaining;

    // Pass absolute sample amplitude and elapsed seconds between updates.
    fun int update(float level, float elapsed, float holdSeconds) {
        if(!(level>=0 && level<=16 && elapsed>0 && elapsed<=10 &&
             holdSeconds>=0 && holdSeconds<=60)) return 0;
        Math.max(0.0,remaining-elapsed)=>remaining;
        if(level>=peakHold || remaining==0) {
            level=>peakHold;
            holdSeconds=>remaining;
        }
        level+(vu-level)*Math.exp(-elapsed*Math.log(100.0)/0.3)=>vu;
        if(level>ppm) level+(ppm-level)*Math.exp(-elapsed*Math.log(5.0)/0.01)=>ppm;
        else Math.max(level,ppm*Math.pow(10.0,-(24.0/2.8)*elapsed/20.0))=>ppm;
        return 1;
    }

    // ITU-R BS.1770-5 Annex 2, four phases at 48 kHz.
    fun static float truePeak(AudioBuffer audio) {
        if(audio==null || !audio.loaded() || audio.sampleRate()!=48000 ||
           audio.frames()>2000000) return -1.0;
        // The published coefficients are exact multiples of 1/8192.
        [[14,90,-161,272,-487,1125,7964,-838,390,-218,122,-68],
         [-239,240,-424,730,-1364,3810,6388,-1641,832,-477,271,-155],
         [-155,271,-477,832,-1641,6388,3810,-1364,730,-424,240,-239],
         [-68,122,-218,390,-838,7964,1125,-487,272,-161,90,14]] @=> int weights[][];
        0.0=>float peak;
        float phases[4];
        for(0=>int channel; channel<audio.channels(); channel++) {
            for(0=>int frame; frame<audio.frames()+11; frame++) {
                for(0=>int phase; phase<4; phase++) 0.0=>phases[phase];
                for(0=>int tap; tap<12; tap++) {
                    frame-tap=>int index;
                    if(index<0 || index>=audio.frames()) continue;
                    audio.valueAt(index,channel)=>float sample;
                    if(tap==0) Math.max(peak,Math.fabs(sample))=>peak;
                    for(0=>int phase; phase<4; phase++) sample*weights[phase][tap] +=> phases[phase];
                }
                for(auto value : phases) Math.max(peak,Math.fabs(value)/8192.0)=>peak;
            }
        }
        return peak;
    }

    // Peak error, RMS error, and normalized dot product for aligned signals.
    fun static vec3 compare(AudioBuffer a, AudioBuffer b) {
        if(a==null || b==null || !a.loaded() || !b.loaded() ||
           a.sampleRate()!=b.sampleRate() || a.channels()!=b.channels() ||
           a.frames()!=b.frames()) return @(-1,-1,0);
        float peak, squares, dot, aa, bb;
        for(0=>int frame; frame<a.frames(); frame++) {
            for(0=>int channel; channel<a.channels(); channel++) {
                a.valueAt(frame,channel)=>float left;
                b.valueAt(frame,channel)=>float right;
                left-right=>float difference;
                Math.max(peak,Math.fabs(difference))=>peak;
                difference*difference +=> squares;
                left*right +=> dot;
                left*left +=> aa;
                right*right +=> bb;
            }
        }
        return @(peak,Math.sqrt(squares/(a.frames()*a.channels())),
                 (aa>0 && bb>0 ? dot/Math.sqrt(aa*bb) : 0.0));
    }
}
