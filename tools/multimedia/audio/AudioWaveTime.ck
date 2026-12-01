@import "./AudioWaveClip.ck";
@import "./AudioWaveEdit.ck";

public class AudioWaveTime {
    fun static int repeatBuffer(AudioBuffer audio, int copies) {
        if(audio==null || !audio.loaded() || copies<1 ||
           copies>33554432/(audio.frames()*audio.channels())) return 0;
        if(copies==1) return 1;
        AudioWaveClip.rawRange(audio,0,audio.frames()) @=> float source[];
        float output[source.size()*copies];
        for(0 => int i; i<output.size(); i++) source[i%source.size()] => output[i];
        return AudioWaveEdit.replace(audio,output);
    }

    // Shape 0 is linear, 1 smoothstep, 2 equal-power.
    fun static int fade(AudioBuffer audio, int first, int frames, int fadeIn, int shape) {
        if(audio==null || !audio.loaded() || first<0 || frames<2 || first>audio.frames()-frames ||
           (fadeIn!=0 && fadeIn!=1) || shape<0 || shape>2) return 0;
        AudioWaveClip.rawRange(audio,first,frames) @=> float output[];
        for(0 => int i; i<frames; i++) {
            i $ float/(frames-1) => float gain;
            if(!fadeIn) 1.0-gain => gain;
            if(shape==1) gain*gain*(3.0-2.0*gain) => gain;
            else if(shape==2) Math.sin(gain*pi*0.5) => gain;
            for(0 => int channel; channel<audio.channels(); channel++)
                gain *=> output[i*audio.channels()+channel];
        }
        return AudioWaveEdit.splice(audio,first,frames,output);
    }
}
