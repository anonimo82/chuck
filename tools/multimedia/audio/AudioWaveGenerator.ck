@import "AudioIO";

public class AudioWaveGenerator {
    // Override for a custom offline generator.
    fun float sample(int frame, int rate) { return 0.0; }

    fun int render(AudioBuffer result, int frames, int rate) {
        if(result==null || !valid(frames,rate)) return 0;
        float output[frames];
        for(0 => int frame; frame<frames; frame++) sample(frame,rate) => output[frame];
        return result.importSamples(rate,1,output);
    }

    fun static int valid(int frames, int rate) {
        return frames>=1 && frames<=33554432 && rate>=1 && rate<=384000;
    }

    fun static int tone(AudioBuffer result, int frames, int rate, int shape, float frequency, float amplitude) {
        return sweep(result,frames,rate,shape,frequency,frequency,amplitude,amplitude,0);
    }

    // Shapes are sine, triangle, square and saw in order. Sweeps integrate phase.
    fun static int sweep(AudioBuffer result, int frames, int rate, int shape,
                         float startHz, float endHz, float startGain, float endGain, int logarithmic) {
        if(result==null || !valid(frames,rate) || shape<0 || shape>3 ||
           !(startHz>0.0 && startHz<rate*0.5 && endHz>0.0 && endHz<rate*0.5 &&
             startGain>=0.0 && startGain<=1.0 && endGain>=0.0 && endGain<=1.0) ||
           (logarithmic!=0 && logarithmic!=1)) return 0;
        float output[frames];
        0.0 => float phase;
        Math.max(1,frames-1) => float span;
        for(0 => int i; i<frames; i++) {
            i/span => float t;
            Math.sin(2.0*pi*phase) => float value;
            if(shape==1) 1.0-4.0*Math.fabs(phase-0.5) => value;
            if(shape==2) (phase<0.5 ? 1.0 : -1.0) => value;
            if(shape==3) 2.0*phase-1.0 => value;
            value*(startGain+(endGain-startGain)*t) => output[i];
            startHz+(endHz-startHz)*t => float frequency;
            if(logarithmic) startHz*Math.pow(endHz/startHz,t) => frequency;
            frequency/rate +=> phase;
            Math.floor(phase) -=> phase;
        }
        return result.importSamples(rate,1,output);
    }

    fun static int noise(AudioBuffer result, int frames, int rate, int color, int seed) {
        if(result==null || !valid(frames,rate) || color<0 || color>2) return 0;
        float output[frames], rows[16];
        seed & 0x7fffffff => int state;
        0.0 => float brown;
        for(0 => int i; i<frames; i++) {
            (state*1103515245+12345) & 0x7fffffff => state;
            state/1073741824.0-1.0 => float white;
            white => float value;
            if(color==1) {
                for(0 => int row; row<rows.size(); row++) {
                    if(i % (1 << row)!=0) break;
                    (state*1103515245+12345) & 0x7fffffff => state;
                    state/1073741824.0-1.0 => rows[row];
                }
                for(auto row : rows) row +=> value;
                value / rows.size() / 1.0625 => value;
            }
            if(color==2) {
                Math.max(-1.0,Math.min(1.0,brown+white*0.04)) => brown;
                brown => value;
            }
            value => output[i];
        }
        return result.importSamples(rate,1,output);
    }

    fun static int dtmf(AudioBuffer result, int frames, int rate, string symbols, int gap) {
        if(result==null || symbols==null || symbols.length()<1 || symbols.length()>256 ||
           !valid(frames,rate) || rate<4000 || gap<0 || gap>33554432 ||
           (frames+gap)*symbols.length()-gap>33554432) return 0;
        "123A456B789C*0#D" => string keys;
        [697,770,852,941] @=> int rows[];
        [1209,1336,1477,1633] @=> int columns[];
        float samples[(frames+gap)*symbols.length()-gap];
        for(0 => int i; i<symbols.length(); i++) {
            keys.find(symbols.charAt(i)) => int key;
            if(key<0) return 0;
            for(0 => int frame; frame<frames; frame++) {
                2.0*pi*frame/rate => float phase;
                0.5*(Math.sin(rows[key/4]*phase)+Math.sin(columns[key%4]*phase)) =>
                    samples[i*(frames+gap)+frame];
            }
        }
        return result.importSamples(rate,1,samples);
    }

    fun static int rhythm(AudioBuffer result, AudioBuffer hit, int rate, int stepFrames, int pattern[]) {
        if(result==null || pattern==null || pattern.size()<1 || pattern.size()>4096 ||
           !valid(stepFrames,rate) || stepFrames>33554432/pattern.size() ||
           (hit!=null && (!hit.loaded() || hit.channels()!=1 || hit.sampleRate()!=rate))) return 0;
        float output[stepFrames*pattern.size()];
        for(0 => int step; step<pattern.size(); step++) {
            if(pattern[step]<0 || pattern[step]>1) return 0;
            if(!pattern[step]) continue;
            if(hit==null) 1.0 => output[step*stepFrames];
            else {
                for(0 => int i; i<hit.frames() && i<output.size()-step*stepFrames; i++)
                    Math.max(-1.0,Math.min(1.0,output[step*stepFrames+i]+hit.valueAt(i,0))) =>
                        output[step*stepFrames+i];
            }
        }
        return result.importSamples(rate,1,output);
    }

    // Mode 0 is a plucked delay line. Mode 1 is a drum with falling pitch.
    fun static int percussion(AudioBuffer result, int frames, int rate, int mode, float frequency, int seed) {
        if(result==null || !valid(frames,rate) || (mode!=0 && mode!=1) ||
           !(frequency>=1.0 && frequency<rate*0.5)) return 0;
        Math.round(rate/frequency) $ int => int delay;
        float stringDelay[delay], output[frames];
        seed & 0x7fffffff => int state;
        for(0 => int i; i<delay; i++) {
            (state*1103515245+12345) & 0x7fffffff => state;
            state/1073741824.0-1.0 => stringDelay[i];
        }
        0.0 => float phase;
        for(0 => int i; i<frames; i++) {
            if(mode==0) {
                i%delay => int tap;
                stringDelay[tap] => output[i];
                0.4975*(stringDelay[tap]+stringDelay[(tap+1)%delay]) => stringDelay[tap];
            } else {
                i $ float/rate => float time;
                (state*1103515245+12345) & 0x7fffffff => state;
                (0.8*Math.sin(phase)+0.2*(state/1073741824.0-1.0))*Math.exp(-12.0*time) => output[i];
                2.0*pi*frequency*(1.0+2.0*Math.exp(-25.0*time))/rate +=> phase;
            }
        }
        return result.importSamples(rate,1,output);
    }
}
