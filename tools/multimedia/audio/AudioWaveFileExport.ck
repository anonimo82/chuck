@import "./AudioWaveClip.ck";
@import "./AudioWaveMastering.ck";

public class AudioWaveFileExport {
    int sampleRate;
    int bits;
    -1=>int ditherSeed;
    -1=>int normalization;
    -18.0=>float targetDb;
    -1.0=>float ceilingDb;

    // Normalization modes: -1 off, 0 sample peak, 1 LUFS, 2 true peak.
    fun int writeBatch(AudioBuffer source, int starts[], int counts[], string paths[]) {
        if(source==null || !source.loaded() || starts==null || counts==null || paths==null ||
           starts.size()!=counts.size() || starts.size()!=paths.size()) return 0;
        for(0=>int i;i<starts.size();i++)
            if(starts[i]<0 || counts[i]<1 || starts[i]>source.frames()-counts[i]) return 0;
        for(0=>int i;i<starts.size();i++)
            if(!write(source,starts[i],counts[i],paths[i])) return i;
        return starts.size();
    }

    fun int write(AudioBuffer source, int first, int frames, string path) {
        if(path==null || sampleRate<0 || sampleRate>384000 ||
           (bits!=0 && bits!=16 && bits!=24 && bits!=32) ||
           ditherSeed< -1 ||
           (ditherSeed>=0 && bits!=16 && bits!=24) ||
           normalization< -1 || normalization>2 ||
           !(targetDb>= -70 && targetDb<=0 && ceilingDb>= -70 && ceilingDb<=0)) return 0;
        AudioWaveClip clip;
        if(!clip.setRange(source,first,frames,0,"")) return 0;
        AudioBuffer prepared;
        float pcm[frames*clip.audio.channels()];
        if(!clip.audio.readSamples(0,pcm) ||
           !prepared.importSamples(clip.audio.sampleRate(),clip.audio.channels(),pcm)) return 0;
        if(sampleRate>0 && sampleRate!=prepared.sampleRate() && !prepared.resample(sampleRate)) return 0;
        if(normalization==0 && !prepared.normalize(Math.pow(10.0,targetDb/20.0))) return 0;
        if(normalization>=1 && !AudioWaveMastering.normalize(prepared,normalization-1,targetDb,ceilingDb))
            return 0;
        if(bits==0) return prepared.save(path);
        return prepared.savePcm(path,bits,ditherSeed);
    }
}
