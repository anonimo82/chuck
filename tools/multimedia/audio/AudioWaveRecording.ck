@import "AudioIO";

public class AudioWaveRecording {
    // Each routed input occupies one channel. Wait for the scheduled start and trigger.
    fun static int capture(UGen sources[], time start, int frames, float threshold,
                           int waitFrames, AudioBuffer result) {
        if(sources==null || sources.size()<1 || sources.size()>8 || result==null ||
           frames<1 || frames>33554432/sources.size() || start<now ||
           !(threshold>=0.0 && threshold<=1.0) || waitFrames<0 || waitFrames>33554432) return 0;
        for(auto source : sources)
            if(source==null) return 0;
        float samples[frames*sources.size()];
        Gain taps[sources.size()];
        for(0 => int channel; channel<sources.size(); channel++) sources[channel] => taps[channel] => blackhole;
        start => now;
        0 => int captured;
        0 => int waited;
        while(captured<frames) {
            samp => now;
            0.0 => float peak;
            for(auto tap : taps) Math.max(peak,Math.fabs(tap.last())) => peak;
            if(captured==0 && peak<threshold) {
                if(waited>=waitFrames) break;
                waited++;
                continue;
            }
            for(0 => int channel; channel<sources.size(); channel++)
                Math.max(-1.0,Math.min(1.0,taps[channel].last())) => samples[captured*sources.size()+channel];
            captured++;
        }
        for(0 => int channel; channel<sources.size(); channel++) {
            sources[channel] =< taps[channel];
            taps[channel] =< blackhole;
        }
        return captured==frames && result.importSamples((second/samp) $ int,sources.size(),samples);
    }

    fun static int latency(AudioBuffer take, int channel, int reference, float threshold) {
        if(take==null || !take.loaded() || channel<0 || channel>=take.channels() ||
           reference<0 || reference>=take.frames() || !(threshold>0.0 && threshold<=1.0)) return -1;
        for(reference => int frame; frame<take.frames(); frame++)
            if(Math.fabs(take.sampleAt(frame,channel))>=threshold) return frame-reference;
        return -1;
    }

    fun static int overdub(AudioBuffer base, AudioBuffer take, int start, int latencyFrames,
                           float gain, AudioBuffer result) {
        if(base==null || take==null || result==null || !base.loaded() || !take.loaded() ||
           base.sampleRate()!=take.sampleRate() || base.channels()!=take.channels() ||
           start<0 || start>base.frames() || latencyFrames<0 || latencyFrames>=take.frames() ||
           !(gain>=0.0 && gain<=16.0)) return 0;
        Math.max(base.frames(),start+take.frames()-latencyFrames) $ int => int frames;
        if(frames>33554432/base.channels()) return 0;
        float samples[frames*base.channels()];
        for(0 => int frame; frame<frames; frame++) {
            for(0 => int channel; channel<base.channels(); channel++) {
                0.0 => float value;
                if(frame<base.frames()) base.valueAt(frame,channel) => value;
                frame-start+latencyFrames => int recorded;
                if(frame>=start && recorded<take.frames()) take.valueAt(recorded,channel)*gain +=> value;
                Math.max(-1.0,Math.min(1.0,value)) => samples[frame*base.channels()+channel];
            }
        }
        return result.importSamples(base.sampleRate(),base.channels(),samples);
    }
}
