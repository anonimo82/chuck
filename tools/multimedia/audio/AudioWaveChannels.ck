@import "./AudioWaveEdit.ck";

public class AudioWaveChannels {
    // Read one raw channel into a separate mono buffer.
    fun static int separate(AudioBuffer source, int channel, AudioBuffer result) {
        if(source==null || result==null || !source.loaded() ||
           channel<0 || channel>=source.channels()) return 0;
        float samples[source.frames()];
        for(0 => int frame; frame<samples.size(); frame++)
            source.sampleAt(frame,channel) => samples[frame];
        return result.importSamples(source.sampleRate(),1,samples);
    }

    fun static int merge(AudioBuffer inputs[], AudioBuffer result) {
        if(inputs==null || result==null || inputs.size()<1 || inputs.size()>8 ||
           inputs[0]==null || !inputs[0].loaded()) return 0;
        inputs[0].sampleRate() => int rate;
        inputs[0].frames() => int count;
        if(count>33554432/inputs.size()) return 0;
        for(auto input : inputs)
            if(input==null || !input.loaded() || input.channels()!=1 ||
               input.sampleRate()!=rate || input.frames()!=count) return 0;
        float samples[count*inputs.size()];
        for(0 => int frame; frame<count; frame++)
            for(0 => int channel; channel<inputs.size(); channel++)
                inputs[channel].sampleAt(frame,0) => samples[frame*inputs.size()+channel];
        return result.importSamples(rate,inputs.size(),samples);
    }

    fun static int reorder(AudioBuffer audio, int order[]) {
        if(audio==null || !audio.loaded() || order==null ||
           order.size()!=audio.channels()) return 0;
        int used[order.size()];
        for(auto channel : order) {
            if(channel<0 || channel>=order.size() || used[channel]) return 0;
            1 => used[channel];
        }
        float samples[audio.frames()*order.size()];
        for(0 => int frame; frame<audio.frames(); frame++)
            for(0 => int channel; channel<order.size(); channel++)
                audio.sampleAt(frame,order[channel]) => samples[frame*order.size()+channel];
        return AudioWaveEdit.replace(audio,samples);
    }
}
