@import "./AudioWaveClip.ck";

public class AudioWaveEdit {
    fun static AudioWaveClip cut(AudioBuffer audio, int first, int count) {
        AudioWaveClip selection;
        if(!selection.setRange(audio,first,count,first,"")) return null;
        float none[0];
        if(!splice(audio,first,count,none)) return null;
        return selection;
    }

    fun static int duplicate(AudioBuffer audio, int first, int count, int destination) {
        if(audio==null || !audio.loaded() || first<0 || count<1 ||
           first>audio.frames()-count) return 0;
        return splice(audio,destination,0,AudioWaveClip.rawRange(audio,first,count));
    }

    // Replace a frame range with interleaved samples at the existing format.
    fun static int splice(AudioBuffer audio, int first, int removed, float inserted[]) {
        if(audio==null || inserted==null || !audio.loaded() ||
           first<0 || first>audio.frames() || removed<0 || removed>audio.frames()-first)
            return 0;
        audio.channels() => int channels;
        (audio.frames()-removed)*channels => int kept;
        if(inserted.size()%channels || inserted.size()>33554432-kept ||
           kept+inserted.size()<channels) return 0;
        float output[kept+inserted.size()];
        for(0 => int frame; frame<first; frame++)
            for(0 => int c; c<channels; c++)
                audio.sampleAt(frame,c) => output[frame*channels+c];
        for(0 => int i; i<inserted.size(); i++) inserted[i] => output[first*channels+i];
        for(first+removed => int frame; frame<audio.frames(); frame++)
            for(0 => int c; c<channels; c++)
                audio.sampleAt(frame,c) => output[(frame-removed)*channels+c+inserted.size()];
        return replace(audio,output);
    }

    fun static int silence(AudioBuffer audio, int first, int count, int overwrite) {
        if(audio==null || !audio.loaded() || count<1 || count>33554432/audio.channels() ||
           (overwrite!=0 && overwrite!=1)) return 0;
        float zeros[count*audio.channels()];
        return splice(audio,first,overwrite*count,zeros);
    }

    fun static int quiet(AudioBuffer audio, int frame, float threshold) {
        for(0 => int channel; channel<audio.channels(); channel++)
            if(Math.fabs(audio.sampleAt(frame,channel))>threshold) return 0;
        return 1;
    }

    // Keep at most keep frames in a silent run of at least minimum frames.
    fun static int shortenSilence(AudioBuffer audio, float threshold, int minimum, int keep) {
        if(audio==null || !audio.loaded() || !(threshold>=0.0 && threshold<=1.0) ||
           minimum<1 || keep<0 || keep>=minimum) return 0;
        audio.channels() => int channels;
        float output[audio.frames()*channels];
        0 => int write;
        0 => int frame;
        while(frame<audio.frames()) {
            frame+1 => int end;
            quiet(audio,frame,threshold) => int isQuiet;
            if(isQuiet)
                while(end<audio.frames() && quiet(audio,end,threshold)) end++;
            end-frame => int length;
            if(length>=minimum && isQuiet) keep => length;
            for(0 => int i; i<length; i++)
                for(0 => int channel; channel<channels; channel++)
                    audio.sampleAt(frame+i,channel) => output[write++];
            end => frame;
        }
        if(write==0) return 0;
        output.size(write);
        return replace(audio,output);
    }

    fun static int replace(AudioBuffer audio, float output[]) {
        if(audio==null || output==null || !audio.loaded()) return 0;
        audio.gain() => float gain;
        audio.balance() => float balance;
        if(!audio.importSamples(audio.sampleRate(),audio.channels(),output)) return 0;
        audio.gain(gain);
        audio.balance(balance);
        return 1;
    }
}
