@import "./MediaTimelineMixer.ck";

public class MediaTimelineStems {
    AudioBuffer @ stems[0];
    string names[0];
    int busy;

    // Post-fader taps, captured on one sample clock. Each width is 1 or 2.
    fun int capture(MediaTimelineMixer mixer, int strips[], int widths[], time start, int frames) {
        if(busy || mixer==null || strips==null || widths==null || strips.size()<1 ||
           strips.size()>8 || widths.size()!=strips.size() || start<now) return 0;
        UGen @ inputs[0];
        string labels[0];
        int layout[0];
        int used[mixer.strips.size()];
        for(0=>int i; i<strips.size(); i++) {
            strips[i]=>int index;
            mixer.at(index) @=> MediaMixerStrip strip;
            if(strip==null || used[index] || widths[i]<1 || widths[i]>2 ||
               inputs.size()+widths[i]>8 || strip.role==4) return 0;
            1=>used[index];
            layout << widths[i];
            "bus"=>string name;
            if(strip.role==0) "track"=>name;
            else if(strip.role==2) "group"=>name;
            labels << (name+"-"+Std.itoa(index));
            for(0=>int channel; channel<widths[i]; channel++) inputs << mixer.tap(index,channel,2);
        }
        AudioBuffer take;
        1=>busy;
        AudioWaveRecording.capture(inputs,start,frames,0.0,0,take)=>int ok;
        0=>busy;
        if(!ok) return 0;
        AudioBuffer @ captured[0];
        0=>int offset;
        for(auto width : layout) {
            AudioBuffer stem;
            float samples[frames*width];
            for(0=>int frame; frame<frames; frame++)
                for(0=>int channel; channel<width; channel++)
                    take.sampleAt(frame,offset+channel)=>samples[frame*width+channel];
            if(!stem.importSamples(take.sampleRate(),width,samples)) return 0;
            captured << stem;
            width +=> offset;
        }
        captured @=> stems;
        labels @=> names;
        return 1;
    }

    // Save one named output per call using AudioBuffer's exclusive creation.
    fun int save(int index, string prefix) {
        if(index<0 || index>=stems.size() || prefix==null || prefix.length()==0) return 0;
        return stems[index].save(prefix+"-"+names[index]+".wav");
    }
}
