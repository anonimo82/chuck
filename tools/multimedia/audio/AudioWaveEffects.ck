@import "./AudioWaveEdit.ck";

public class AudioWaveEffects {
    fun static int delay(AudioBuffer audio, int delays[], float gains[], float feedback, float wet, int tail) {
        return delaysWithDecay(audio,delays,gains,feedback,0.0,0.0,wet,0,tail);
    }

    fun static int reverb(AudioBuffer audio, int preDelay, float decay, float damping, float wet, int tail) {
        if(audio==null || !audio.loaded() || !(decay>0.0 && decay<=60.0)) return 0;
        int delays[4];
        [0.0297,0.0371,0.0411,0.0437] @=> float times[];
        for(0 => int i; i<delays.size(); i++)
            Math.max(1,Math.round(times[i]*audio.sampleRate())) $ int => delays[i];
        return delaysWithDecay(audio,delays,[0.25,0.25,0.25,0.25],0.0,decay,damping,wet,preDelay,tail);
    }

    fun static int delaysWithDecay(AudioBuffer audio, int delays[], float gains[], float feedback,
                                   float decay, float damping, float wet, int preDelay, int tail) {
        if(audio==null || !audio.loaded() || delays==null || gains==null ||
           delays.size()<1 || delays.size()>16 || gains.size()!=delays.size() ||
           !(Math.fabs(feedback)<1.0 && decay>=0.0 && decay<=60.0 &&
             damping>=0.0 && damping<1.0 && wet>=0.0 && wet<=1.0) ||
           preDelay<0 || preDelay>10000000 || tail<0 || tail>33554432/audio.channels()-audio.frames()) return 0;
        audio.channels() => int channels;
        int offsets[delays.size()];
        float returns[delays.size()];
        0 => int memoryFrames;
        for(0 => int tap; tap<delays.size(); tap++) {
            if(delays[tap]<1 || delays[tap]>33554432/channels-memoryFrames ||
               !(Math.fabs(gains[tap])<=1.0)) return 0;
            memoryFrames => offsets[tap];
            delays[tap] +=> memoryFrames;
            feedback => returns[tap];
            if(decay>0.0) Math.pow(0.001,delays[tap]/(decay*audio.sampleRate())) => returns[tap];
        }
        float ring[memoryFrames*channels], damped[delays.size()*channels];
        float output[(audio.frames()+tail)*channels];
        for(0 => int frame; frame<audio.frames()+tail; frame++) {
            for(0 => int channel; channel<channels; channel++) {
                0.0 => float direct;
                0.0 => float send;
                if(frame<audio.frames()) audio.sampleAt(frame,channel) => direct;
                if(frame>=preDelay && frame-preDelay<audio.frames())
                    audio.sampleAt(frame-preDelay,channel) => send;
                0.0 => float sum;
                for(0 => int tap; tap<delays.size(); tap++) {
                    (offsets[tap]+frame%delays[tap])*channels+channel => int slot;
                    tap*channels+channel => int state;
                    ring[slot]*gains[tap] +=> sum;
                    damping*damped[state]+(1.0-damping)*ring[slot] => damped[state];
                    send+returns[tap]*damped[state] => ring[slot];
                }
                Math.max(-1.0,Math.min(1.0,(1.0-wet)*direct+wet*sum)) => output[frame*channels+channel];
            }
        }
        return AudioWaveEdit.replace(audio,output);
    }

    // Modes 0/1/2 are hard clipping, soft saturation and cubic shaping.
    fun static int shape(AudioBuffer audio, int mode, float drive) {
        if(audio==null || !audio.loaded() || mode<0 || mode>2 || !(drive>0.0 && drive<=64.0))
            return 0;
        AudioWaveClip.rawRange(audio,0,audio.frames()) @=> float output[];
        for(0 => int i; i<output.size(); i++) {
            output[i]*drive => float value;
            if(mode==1) Math.tanh(value) => value;
            else {
                Math.max(-1.0,Math.min(1.0,value)) => value;
                if(mode==2) 1.5*value-0.5*value*value*value => value;
            }
            value => output[i];
        }
        return AudioWaveEdit.replace(audio,output);
    }

    // Modes 0/1/2 are tremolo, four-stage phaser and resonant wah.
    fun static int modulate(AudioBuffer audio, int mode, float hz, float low, float high, float depth) {
        if(audio==null || !audio.loaded() || mode<0 || mode>2 ||
           !(hz>0.0 && hz<=100.0 && depth>=0.0 && depth<=1.0) ||
           (mode!=0 && !(low>=10.0 && high>low && high<audio.sampleRate()*0.49))) return 0;
        AudioWaveClip.rawRange(audio,0,audio.frames()) @=> float samples[];
        float first[4*audio.channels()], last[4*audio.channels()];
        for(0 => int frame; frame<audio.frames(); frame++) {
            0.5+0.5*Math.sin(2.0*pi*hz*frame/audio.sampleRate()) => float phase;
            low+(high-low)*phase => float center;
            for(0 => int channel; channel<audio.channels(); channel++) {
                frame*audio.channels()+channel => int index;
                samples[index] => float input;
                input => float filtered;
                if(mode==0) input*(1.0-depth*(1.0-phase)) => filtered;
                else if(mode==1) {
                    Math.tan(pi*center/audio.sampleRate()) => float tangent;
                    (1.0-tangent)/(1.0+tangent) => float coefficient;
                    for(0 => int stage; stage<4; stage++) {
                        stage*audio.channels()+channel => int state;
                        -coefficient*filtered+first[state]+coefficient*last[state] => float next;
                        filtered => first[state];
                        next => last[state] => filtered;
                    }
                    input+(filtered-input)*depth*0.5 => filtered;
                } else {
                    2.0*pi*center/audio.sampleRate() => float angle;
                    Math.sin(angle)/6.0 => float alpha;
                    (alpha*(input-first[2*channel+1])+2.0*Math.cos(angle)*last[2*channel]-
                     (1.0-alpha)*last[2*channel+1])/(1.0+alpha) => filtered;
                    first[2*channel] => first[2*channel+1];
                    input => first[2*channel];
                    last[2*channel] => last[2*channel+1];
                    filtered => last[2*channel];
                    input+(filtered-input)*depth => filtered;
                }
                Math.max(-1.0,Math.min(1.0,filtered)) => samples[index];
            }
        }
        return AudioWaveEdit.replace(audio,samples);
    }
}
