@import "AudioIO";

public class AudioWaveClip {
    AudioBuffer audio;
    string label;
    int start;

    fun int move(int frame) {
        if(!audio.loaded() || frame<0 || frame>1000000000-audio.frames()) return 0;
        frame => start;
        return 1;
    }

    fun int setRange(AudioBuffer source, int first, int count, int frame, string name) {
        if(source==null || name==null || !source.loaded() ||
           first<0 || count<1 || first>source.frames()-count ||
           frame<0 || frame>1000000000-count) return 0;
        source.channels() => int channels;
        source.gain() => float gain;
        source.balance() => float balance;
        rawRange(source,first,count) @=> float samples[];
        if(!audio.importSamples(source.sampleRate(),channels,samples)) return 0;
        audio.gain(gain);
        audio.balance(balance);
        frame => start;
        name => label;
        return 1;
    }

    fun static float[] rawRange(AudioBuffer source, int first, int count) {
        if(source==null || !source.loaded() || first<0 || count<1 ||
           first>source.frames()-count) return null;
        source.channels() => int channels;
        float samples[count*channels];
        for(0 => int i; i<count; i++)
            for(0 => int channel; channel<channels; channel++)
                source.sampleAt(first+i,channel) => samples[i*channels+channel];
        return samples;
    }
}
