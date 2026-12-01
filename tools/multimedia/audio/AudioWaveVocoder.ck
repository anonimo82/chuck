@import "./AudioWaveEdit.ck";

public class AudioWaveVocoder {
    // Mono envelope carrier modulation with logarithmically spaced resonant bands.
    fun static int render(AudioBuffer voice, AudioBuffer carrier, AudioBuffer result,
                          int bands, float low, float high, float release) {
        if(voice==null || carrier==null || result==null || !voice.loaded() || !carrier.loaded() ||
           voice.channels()!=1 || carrier.channels()!=1 || voice.sampleRate()!=carrier.sampleRate() ||
           voice.frames()!=carrier.frames() || voice.frames()>1000000 || bands<4 || bands>32 ||
           !(low>=10.0 && high>low && high<voice.sampleRate()*0.49 && release>0 && release<=1))
            return 0;
        float output[voice.frames()], envelope[bands], alpha[bands], coefficient[bands];
        vec4 controlState[bands], carrierState[bands];
        Math.exp(-1.0/(release*voice.sampleRate())) => float memory;
        for(0 => int band; band<bands; band++) {
            2.0*pi*low*Math.pow(high/low,band $ float/(bands-1))/voice.sampleRate() => float angle;
            Math.sin(angle)*0.25 => alpha[band];
            2.0*Math.cos(angle) => coefficient[band];
        }
        for(0 => int frame; frame<voice.frames(); frame++) {
            voice.valueAt(frame,0) => float control;
            carrier.valueAt(frame,0) => float input;
            0.0 => float total;
            for(0 => int band; band<bands; band++) {
                tick(control,controlState[band],alpha[band],coefficient[band]) => vec4 controlNext;
                tick(input,carrierState[band],alpha[band],coefficient[band]) => vec4 carrierNext;
                controlNext => controlState[band];
                carrierNext => carrierState[band];
                Math.max(Math.fabs(controlNext.z),envelope[band]*memory) => envelope[band];
                envelope[band]*carrierNext.z +=> total;
            }
            Math.max(-1.0,Math.min(1.0,total)) => output[frame];
        }
        return result.importSamples(voice.sampleRate(),1,output);
    }

    fun static vec4 tick(float input, vec4 state, float alpha, float coefficient) {
        (alpha*(input-state.y)+coefficient*state.z-(1.0-alpha)*state.w)/(1.0+alpha) => float value;
        return @(input,state.x,value,state.z);
    }
}
