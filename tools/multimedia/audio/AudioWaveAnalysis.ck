@import "AudioIO";

public class AudioWaveAnalysis {
    // Minimum, maximum, absolute peak, mean (DC offset), and RMS.
    fun static float[] statistics(AudioBuffer audio, int channel, int first, int frames) {
        float output[0];
        if(audio==null || !audio.loaded() || channel<0 || channel>=audio.channels() ||
           first<0 || frames<1 || first>audio.frames()-frames) return output;
        1.0 => float low;
        -1.0 => float high;
        0.0 => float sum;
        0.0 => float squares;
        for(0 => int i; i<frames; i++) {
            audio.valueAt(first+i,channel) => float value;
            Math.min(low,value) => low;
            Math.max(high,value) => high;
            value +=> sum;
            value*value +=> squares;
        }
        return [low,high,Math.max(-low,high),sum/frames,Math.sqrt(squares/frames)];
    }

    fun static float contrast(AudioBuffer audio, int channel, int voiceStart, int voiceFrames,
                              int noiseStart, int noiseFrames) {
        statistics(audio,channel,voiceStart,voiceFrames) @=> float voice[];
        statistics(audio,channel,noiseStart,noiseFrames) @=> float noise[];
        if(voice.size()!=5 || noise.size()!=5) return Math.sqrt(-1.0);
        return 20.0*Math.log10(Math.max(1e-12,voice[4])/Math.max(1e-12,noise[4]));
    }

    // Triples store start, exclusive end, and the active flag.
    fun static int[] regions(AudioBuffer audio, int blockFrames, float threshold) {
        int output[0];
        if(audio==null || !audio.loaded() || blockFrames<1 || blockFrames>33554432 ||
           !(threshold>0.0 && threshold<=1.0) ||
           (audio.frames()+blockFrames-1)/blockFrames>100000) return output;
        0 => int start;
        -1 => int previous;
        for(0 => int block; block<audio.frames(); blockFrames +=> block) {
            Math.min(audio.frames(),block+blockFrames) $ int => int end;
            0 => int active;
            for(block => int frame; frame<end && !active; frame++)
                for(0 => int channel; channel<audio.channels(); channel++)
                    if(Math.fabs(audio.valueAt(frame,channel))>=threshold) 1=>active;
            if(previous>=0 && active!=previous) {
                output << start << block << previous;
                block => start;
            }
            active => previous;
        }
        output << start << audio.frames() << previous;
        return output;
    }

    // Detect positive changes in the RMS envelope on a fixed frame grid.
    fun static int[] attacks(AudioBuffer audio, int channel, int hop, float threshold, int separation) {
        int events[0];
        if(audio==null || !audio.loaded() || channel<0 || channel>=audio.channels() ||
           hop<1 || hop>audio.frames() || audio.frames()/hop>100000 ||
           separation<0 || separation>audio.frames() || !(threshold>0.0 && threshold<=1.0))
            return events;
        0.0 => float previous;
        -separation => int last;
        for(0 => int frame; frame+hop<=audio.frames(); hop +=> frame) {
            statistics(audio,channel,frame,hop)[4] => float level;
            if(level-previous>=threshold && frame-last>=separation) {
                events << frame;
                frame => last;
            }
            level => previous;
        }
        return events;
    }

    // Infer a regular beat grid from the median interval between detected events.
    fun static int[] beats(int events[], int frames, int sampleRate) {
        int output[0], intervals[0];
        if(events==null || events.size()<3 || events.size()>100000 ||
           frames<1 || frames>33554432 || sampleRate<1 || sampleRate>384000 ||
           events[0]<0 || events[0]>=frames) return output;
        for(1 => int i; i<events.size(); i++) {
            if(events[i]<=events[i-1] || events[i]>=frames) return output;
            events[i]-events[i-1] => int interval;
            if(interval>=0.25*sampleRate && interval<=2*sampleRate) intervals << interval;
        }
        if(intervals.size()<2) return output;
        intervals.sort();
        intervals[intervals.size()/2] => int period;
        if(frames/period>100000) return output;
        for(events[0] => int frame; frame<frames; period +=> frame) output << frame;
        return output;
    }

    // Half-open intervals bounded by the inferred beat grid and clip edges.
    fun static int[] rhythmicSegments(AudioBuffer audio, int channel, int hop,
                                      float threshold, int separation) {
        int ranges[0];
        if(audio==null || !audio.loaded()) return ranges;
        beats(attacks(audio,channel,hop,threshold,separation),audio.frames(),audio.sampleRate())
            @=> int grid[];
        if(!grid.size()) return ranges;
        0=>int first;
        for(auto beat : grid) {
            if(beat<=first) continue;
            ranges << first << beat;
            beat=>first;
        }
        ranges << first << audio.frames();
        return ranges;
    }
}
