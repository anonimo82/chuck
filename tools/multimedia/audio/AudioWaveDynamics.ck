@import "./AudioWaveEdit.ck";

public class AudioWaveDynamics {
    fun static int compress(AudioBuffer audio, float threshold, float ratio, float attack,
                            float release, float knee, float makeup) {
        return process(audio,audio,0,threshold,ratio,attack,release,knee,makeup);
    }

    fun static int limit(AudioBuffer audio, float ceiling, float release) {
        return process(audio,audio,1,ceiling,1.0,0.0,release,0.0,0.0);
    }

    fun static int gate(AudioBuffer audio, float threshold, float attenuation, float attack, float release) {
        return process(audio,audio,2,threshold,attenuation,attack,release,0.0,0.0);
    }

    fun static int duck(AudioBuffer audio, AudioBuffer control, float threshold,
                        float attenuation, float attack, float release) {
        return process(audio,control,3,threshold,attenuation,attack,release,0.0,0.0);
    }

    fun static int process(AudioBuffer audio, AudioBuffer control, int mode, float threshold,
                           float amount, float attack, float release, float knee, float makeup) {
        if(audio==null || control==null || !audio.loaded() || !control.loaded() ||
           audio.sampleRate()!=control.sampleRate() || audio.frames()!=control.frames() ||
           mode<0 || mode>3 || !(threshold>= -120.0 && threshold<=0.0 &&
           attack>=0.0 && attack<=60.0 && release>=0.0 && release<=60.0 &&
           knee>=0.0 && knee<=48.0 && makeup>=0.0 && makeup<=24.0) ||
           (mode==0 && !(amount>=1.0 && amount<=1000.0)) ||
           (mode>=2 && !(amount>=0.0 && amount<=120.0))) return 0;
        Math.pow(10.0,threshold/20.0) => float level;
        Math.pow(10.0,makeup/20.0) => float boost;
        0.0 => float attackMemory;
        0.0 => float releaseMemory;
        if(attack>0.0) Math.exp(-1.0/(attack*audio.sampleRate())) => attackMemory;
        if(release>0.0) Math.exp(-1.0/(release*audio.sampleRate())) => releaseMemory;
        AudioWaveClip.rawRange(audio,0,audio.frames()) @=> float samples[];
        1.0 => float gain;
        for(0 => int frame; frame<audio.frames(); frame++) {
            0.0 => float peak;
            for(0 => int channel; channel<control.channels(); channel++)
                Math.max(peak,Math.fabs(control.sampleAt(frame,channel))) => peak;
            1.0 => float desired;
            if(mode==0) {
                20.0*Math.log10(Math.max(1e-12,peak))-threshold => float excess;
                Math.max(0.0,excess) => float over;
                if(knee>0.0 && Math.fabs(excess)<knee*0.5)
                    (excess+knee*0.5)*(excess+knee*0.5)/(2.0*knee) => over;
                Math.pow(10.0,(-over*(1.0-1.0/amount))/20.0) => desired;
            } else if(mode==1 && peak>level) level/peak => desired;
            else if((mode==2 && peak<level) || (mode==3 && peak>=level))
                Math.pow(10.0,-amount/20.0) => desired;
            (desired<gain ? attackMemory : releaseMemory) => float memory;
            desired+memory*(gain-desired) => gain;
            if(mode==1) Math.min(gain,desired) => gain;
            for(0 => int channel; channel<audio.channels(); channel++) {
                frame*audio.channels()+channel => int index;
                Math.max(-1.0,Math.min(1.0,samples[index]*gain*boost)) => samples[index];
            }
        }
        return AudioWaveEdit.replace(audio,samples);
    }
}
