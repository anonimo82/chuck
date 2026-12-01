@import "AudioIO";

public class AudioWavePlayback {
    // channel -1 routes all channels. Otherwise, route only the specified channel.
    fun static int play(AudioBuffer audio, int first, int frames, float speed,
                        int repeats, int channel, UGen sinks[]) {
        if(audio==null || !audio.loaded() || first<0 || frames<1 || first>audio.frames()-frames ||
           !(speed>=0.125 && speed<=8.0) || repeats<1 || repeats>1024 ||
           channel< -1 || channel>=audio.channels() || sinks==null) return 0;
        (channel<0 ? audio.channels() : 1) => int channels;
        if(sinks.size()!=channels || frames>33554432/channels) return 0;
        for(auto sink : sinks)
            if(sink==null) return 0;
        float samples[frames*channels];
        for(0 => int frame; frame<frames; frame++)
            for(0 => int c; c<channels; c++)
                audio.valueAt(first+frame,channel<0 ? c : channel) => samples[frame*channels+c];
        speed*audio.sampleRate()/(second/samp) => float advance;
        if(Math.ceil(frames/advance)*repeats>33554432) return 0;
        Step sources[channels];
        for(0 => int c; c<channels; c++) sources[c] => sinks[c];
        repeat(repeats) {
            for(0.0 => float phase; phase<frames; advance +=> phase) {
                Math.floor(phase) $ int => int left;
                Math.min(frames-1,left+1) $ int => int right;
                for(0 => int c; c<channels; c++) {
                    samples[left*channels+c] => float a;
                    a+(samples[right*channels+c]-a)*(phase-left) => sources[c].next;
                }
                samp => now;
            }
        }
        for(0 => int c; c<channels; c++) sources[c] =< sinks[c];
        return 1;
    }
}
