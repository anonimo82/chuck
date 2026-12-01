@import "./AudioWaveLevels.ck";
@import "./AudioWaveMeter.ck";

public class AudioWaveMastering {
    // Mode 0 matches LUFS; mode 1 matches dBTP. Both enforce the ceiling.
    fun static int normalize(AudioBuffer audio, int mode, float target, float ceiling) {
        if(audio==null || !audio.loaded() || audio.sampleRate()!=48000 ||
           audio.frames()>2000000 || (mode!=0 && mode!=1) ||
           !(target>= -70.0 && target<=0.0 && ceiling>= -70.0 && ceiling<=0.0)) return 0;
        if(mode==1 && target>ceiling) return 0;
        AudioBuffer staged;
        float pcm[audio.frames()*audio.channels()];
        if(!audio.readSamples(0,pcm) || !staged.importSamples(48000,audio.channels(),pcm)) return 0;
        AudioWaveMeter.truePeak(staged)=>float peak;
        if(!(peak>0.0)) return 0;
        (mode==0 ? AudioWaveLevels.lufs(staged) : 20.0*Math.log10(peak))=>float measured;
        Math.pow(10.0,(target-measured)/20.0)=>float factor;
        if(!(factor>0.0 && factor<=16.0 && peak*factor<=Math.pow(10.0,ceiling/20.0)+1e-9) ||
           !AudioWaveLevels.gain(staged,factor)) return 0;
        if(mode==0 && !(Math.fabs(AudioWaveLevels.lufs(staged)-target)<=0.05)) return 0;
        return audio.copyFrom(staged);
    }
}
