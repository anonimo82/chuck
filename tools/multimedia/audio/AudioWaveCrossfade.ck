@import "./AudioWaveMix.ck";

public class AudioWaveCrossfade {
    fun static int clips(AudioWaveClip left, AudioWaveClip right, int shape, AudioBuffer result) {
        if(left==null || right==null || result==null || left.start<0 || right.start<left.start ||
           result==left.audio || result==right.audio) return 0;
        return render(left.audio,right.audio,right.start-left.start,shape,result);
    }

    fun static int tracks(AudioWaveTrack left, AudioWaveTrack right, int channels, int offset,
                          int shape, AudioBuffer result) {
        if(left==null || right==null || result==null || left.rate!=right.rate) return 0;
        for(auto clip : left.clips)
            if(clip==null || result==clip.audio) return 0;
        for(auto clip : right.clips)
            if(clip==null || result==clip.audio) return 0;
        AudioWaveProject project;
        if(!project.create(left.rate)) return 0;
        AudioBuffer a,b;
        project.tracks << left;
        if(!AudioWaveMix.render(project,channels,a)) return 0;
        right @=> project.tracks[0];
        if(!AudioWaveMix.render(project,channels,b)) return 0;
        return render(a,b,offset,shape,result);
    }

    // Right starts at offset. The overlap uses complementary amplitude or power.
    fun static int render(AudioBuffer left, AudioBuffer right, int offset, int shape, AudioBuffer result) {
        if(left==null || right==null || result==null || !left.loaded() || !right.loaded() ||
           left.sampleRate()!=right.sampleRate() || left.channels()!=right.channels() ||
           offset<0 || offset>=left.frames() || left.frames()-offset>right.frames() ||
           offset>33554432/left.channels()-right.frames() || shape<0 || shape>1) return 0;
        left.channels() => int channels;
        left.frames()-offset => int overlap;
        float output[(offset+right.frames())*channels];
        for(0 => int frame; frame<offset+right.frames(); frame++) {
            0.0 => float rightGain;
            1.0 => float leftGain;
            if(frame>=offset && frame<left.frames()) {
                (overlap==1 ? 0.5 : (frame-offset) $ float/(overlap-1)) => float t;
                t => rightGain;
                1.0-t => leftGain;
                if(shape) {
                    Math.sin(t*pi*0.5) => rightGain;
                    Math.cos(t*pi*0.5) => leftGain;
                }
            } else if(frame>=left.frames()) {
                0.0 => leftGain;
                1.0 => rightGain;
            }
            for(0 => int channel; channel<channels; channel++) {
                0.0 => float value;
                if(frame<left.frames()) left.valueAt(frame,channel)*leftGain +=> value;
                if(frame>=offset) right.valueAt(frame-offset,channel)*rightGain +=> value;
                Math.max(-1.0,Math.min(1.0,value)) => output[frame*channels+channel];
            }
        }
        return result.importSamples(left.sampleRate(),channels,output);
    }
}
