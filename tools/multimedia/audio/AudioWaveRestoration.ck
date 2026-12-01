@import "./AudioWaveEdit.ck";

public class AudioWaveRestoration {
    fun static int[] clipping(AudioBuffer audio, float threshold) {
        int frames[0];
        if(audio==null || !audio.loaded() || !(threshold>0.0 && threshold<=1.0))
            return frames;
        for(0 => int frame; frame<audio.frames(); frame++) {
            for(0 => int channel; channel<audio.channels(); channel++) {
                if(Math.fabs(audio.sampleAt(frame,channel))<threshold) continue;
                frames << frame;
                break;
            }
        }
        return frames;
    }

    // Infer a short saturated peak from the samples and slopes around it.
    fun static int repairClipping(AudioBuffer audio, float threshold, int maximum) {
        if(audio==null || !audio.loaded() || !(threshold>0.0 && threshold<=1.0) ||
           maximum<1 || maximum>256) return 0;
        AudioWaveClip.rawRange(audio,0,audio.frames()) @=> float samples[];
        1.0 => float peak;
        for(0 => int channel; channel<audio.channels(); channel++) {
            2 => int frame;
            while(frame<audio.frames()-2) {
                if(Math.fabs(audio.sampleAt(frame,channel))<threshold ||
                   Math.fabs(audio.sampleAt(frame-1,channel))>=threshold) {
                    frame++;
                    continue;
                }
                frame+1 => int end;
                while(end<audio.frames() && Math.fabs(audio.sampleAt(end,channel))>=threshold) end++;
                if(end>=audio.frames()-1 || end-frame>maximum) {
                    end => frame;
                    continue;
                }
                audio.sampleAt(frame-1,channel) => float left;
                audio.sampleAt(end,channel) => float right;
                end-frame+1 => int span;
                span*(left-audio.sampleAt(frame-2,channel)) => float rise;
                span*(audio.sampleAt(end+1,channel)-right) => float fall;
                for(frame => int i; i<end; i++) {
                    (i-frame+1.0)/span => float t;
                    t*t => float square;
                    square*t => float cube;
                    (2*cube-3*square+1)*left+(cube-2*square+t)*rise+
                        (3*square-2*cube)*right+(cube-square)*fall => float value;
                    value => samples[i*audio.channels()+channel];
                    Math.max(peak,Math.fabs(value)) => peak;
                }
                end => frame;
            }
        }
        if(peak>1.0)
            for(0 => int i; i<samples.size(); i++) peak /=> samples[i];
        return AudioWaveEdit.replace(audio,samples);
    }

    fun static int notch(AudioBuffer audio, float frequency, float q, int harmonics) {
        if(audio==null || !audio.loaded() || !(frequency>0 && frequency<audio.sampleRate()*0.5 &&
           q>=0.1 && q<=1000.0) || harmonics<1 || harmonics>32) return 0;
        AudioWaveClip.rawRange(audio,0,audio.frames()) @=> float samples[];
        for(1 => int harmonic; harmonic<=harmonics && harmonic*frequency<audio.sampleRate()*0.5;
            harmonic++) {
            2.0*pi*harmonic*frequency/audio.sampleRate() => float angle;
            -2.0*Math.cos(angle) => float middle;
            Math.sin(angle)/(2.0*q) => float alpha;
            for(0 => int channel; channel<audio.channels(); channel++) {
                float x1, x2, y1, y2;
                for(0 => int frame; frame<audio.frames(); frame++) {
                    frame*audio.channels()+channel => int index;
                    samples[index] => float input;
                    (input+middle*x1+x2-middle*y1-(1.0-alpha)*y2)/(1.0+alpha) => float output;
                    x1 => x2; input => x1;
                    y1 => y2; output => y1;
                    output => samples[index];
                }
            }
        }
        return publish(audio,samples);
    }

    // A linked band detector attenuates only the selected vocal band.
    fun static int deEss(AudioBuffer audio, float low, float high, float threshold, float attenuation) {
        if(audio==null || !audio.loaded() ||
           !(low>0.0 && high>low && high<audio.sampleRate()*0.5 &&
             threshold>0.0 && threshold<=1.0 && attenuation>=0.0 && attenuation<=1.0)) return 0;
        AudioWaveClip.rawRange(audio,0,audio.frames()) @=> float samples[];
        float band[audio.channels()], fast[audio.channels()], slow[audio.channels()];
        1.0-Math.exp(-2.0*pi*high/audio.sampleRate()) => float highCoefficient;
        1.0-Math.exp(-2.0*pi*low/audio.sampleRate()) => float lowCoefficient;
        Math.exp(-1.0/(0.02*audio.sampleRate())) => float decay;
        0.0 => float detector;
        for(0 => int frame; frame<audio.frames(); frame++) {
            detector*decay => detector;
            for(0 => int channel; channel<audio.channels(); channel++) {
                samples[frame*audio.channels()+channel] => float input;
                highCoefficient*(input-fast[channel]) +=> fast[channel];
                lowCoefficient*(input-slow[channel]) +=> slow[channel];
                fast[channel]-slow[channel] => band[channel];
                Math.max(detector,Math.fabs(band[channel])) => detector;
            }
            if(detector>threshold)
                for(0 => int channel; channel<audio.channels(); channel++)
                    attenuation*(1.0-threshold/detector)*band[channel] -=>
                        samples[frame*audio.channels()+channel];
        }
        return publish(audio,samples);
    }

    fun static int publish(AudioBuffer audio, float samples[]) {
        for(0 => int i; i<samples.size(); i++)
            Math.max(-1.0,Math.min(1.0,samples[i])) => samples[i];
        return AudioWaveEdit.replace(audio,samples);
    }
}
