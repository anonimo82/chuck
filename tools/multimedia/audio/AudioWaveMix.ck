@import "./AudioWaveProject.ck";
@import "./AudioWaveEdit.ck";
@import "KeyframeIO";

public class AudioWaveMix {
    fun static int render(AudioWaveProject project, int channels, AudioBuffer result) {
        if(project==null || result==null || project.rate<1 || (channels!=1 && channels!=2))
            return 0;
        0 => int frames;
        for(auto track : project.tracks) {
            if(track==null || track.rate!=project.rate || (track.channels!=1 && track.channels!=2))
                return 0;
            for(auto clip : track.clips) {
                if(clip==null || !clip.audio.loaded() || clip.start<0 ||
                   clip.audio.sampleRate()!=project.rate || clip.audio.channels()!=track.channels ||
                   clip.start>33554432/channels-clip.audio.frames() || clip.audio==result)
                    return 0;
                Math.max(frames,clip.start+clip.audio.frames()) $ int => frames;
            }
        }
        if(frames<1) return 0;
        float output[frames*channels];
        for(auto track : project.tracks) {
            for(auto clip : track.clips) {
                for(0 => int frame; frame<clip.audio.frames(); frame++) {
                    clip.audio.valueAt(frame,0) => float left;
                    left => float right;
                    if(track.channels==2) clip.audio.valueAt(frame,1) => right;
                    (clip.start+frame)*channels => int offset;
                    if(channels==1) (left+right)*0.5 +=> output[offset];
                    else {
                        left +=> output[offset];
                        right +=> output[offset+1];
                    }
                }
            }
        }
        for(0 => int i; i<output.size(); i++)
            Math.max(-1.0,Math.min(1.0,output[i])) => output[i];
        return result.importSamples(project.rate,channels,output);
    }

    fun static int envelope(AudioBuffer audio, KeyframeCurve curve) {
        if(audio==null || !audio.loaded() || curve==null || curve.count()<1) return 0;
        AudioWaveClip.rawRange(audio,0,audio.frames()) @=> float samples[];
        audio.channels() => int channels;
        for(0 => int frame; frame<audio.frames(); frame++) {
            curve.valueAt(frame $ float/audio.sampleRate()) => float gain;
            if(!(gain>=0.0 && gain<=16.0)) return 0;
            for(0 => int channel; channel<channels; channel++) {
                frame*channels+channel => int index;
                Math.max(-1.0,Math.min(1.0,samples[index]*gain)) => samples[index];
            }
        }
        return AudioWaveEdit.replace(audio,samples);
    }
}
