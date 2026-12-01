@import "./AudioWaveEdit.ck";

public class AudioWaveRepair {
    fun static int interpolate(AudioBuffer audio, int first, int frames) {
        if(audio==null || !audio.loaded() || first<1 || frames<1 ||
           first>=audio.frames()-frames) return 0;
        float output[frames*audio.channels()];
        for(0 => int channel; channel<audio.channels(); channel++) {
            audio.sampleAt(first-1,channel) => float left;
            audio.sampleAt(first+frames,channel) => float right;
            for(0 => int frame; frame<frames; frame++)
                left+(right-left)*(frame+1.0)/(frames+1.0) => output[frame*audio.channels()+channel];
        }
        return AudioWaveEdit.splice(audio,first,frames,output);
    }

    // Replace short excursions bounded by mutually similar neighbors.
    fun static int declick(AudioBuffer audio, float threshold, int width) {
        if(audio==null || !audio.loaded() || !(threshold>0.0 && threshold<=2.0) ||
           width<1 || width>32) return 0;
        AudioWaveClip.rawRange(audio,0,audio.frames()) @=> float output[];
        for(0 => int channel; channel<audio.channels(); channel++) {
            for(1 => int frame; frame+1<audio.frames(); frame++) {
                audio.sampleAt(frame-1,channel) => float left;
                if(Math.fabs(audio.sampleAt(frame,channel)-left)<threshold) continue;
                for(1 => int run; run<=width && frame+run<audio.frames(); run++) {
                    audio.sampleAt(frame+run,channel) => float right;
                    if(Math.fabs(right-left)>threshold*0.25) continue;
                    for(0 => int i; i<run; i++)
                        left+(right-left)*(i+1.0)/(run+1.0) => output[(frame+i)*audio.channels()+channel];
                    run-1 +=> frame;
                    break;
                }
            }
        }
        return AudioWaveEdit.replace(audio,output);
    }
}
