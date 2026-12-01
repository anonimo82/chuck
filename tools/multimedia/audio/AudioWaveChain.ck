@import "./AudioWaveEffect.ck";

public class AudioWaveChain {
    AudioWaveEffect @ effects[0];
    int bypassed[0];

    fun int add(AudioWaveEffect effect) {
        if(effect==null || effects.size()>=256) return -1;
        effects << effect;
        bypassed << 0;
        return effects.size()-1;
    }

    fun int bypass(int index, int flag) {
        if(index<0 || index>=effects.size() || effects.size()!=bypassed.size() ||
           (flag!=0 && flag!=1)) return 0;
        flag => bypassed[index];
        return 1;
    }

    fun int move(int from, int to) {
        if(from<0 || from>=effects.size() || to<0 || to>=effects.size() ||
           effects.size()!=bypassed.size()) return 0;
        effects[from] @=> AudioWaveEffect effect;
        bypassed[from] => int flag;
        for(from => int i; i<to; i++) {
            effects[i+1] @=> effects[i];
            bypassed[i+1] => bypassed[i];
        }
        for(from => int i; i>to; i--) {
            effects[i-1] @=> effects[i];
            bypassed[i-1] => bypassed[i];
        }
        effect @=> effects[to];
        flag => bypassed[to];
        return 1;
    }

    fun int render(AudioBuffer source, AudioBuffer result) {
        if(source==null || result==null || source==result || effects.size()!=bypassed.size())
            return 0;
        AudioBuffer staged;
        if(!staged.copyFrom(source)) return 0;
        for(0 => int i; i<effects.size(); i++) {
            if(effects[i]==null || (!bypassed[i] && !effects[i].process(staged))) return 0;
        }
        return result.copyFrom(staged);
    }
}
