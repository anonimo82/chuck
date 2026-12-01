@import "./AudioWaveChain.ck";
@import "./AudioWaveEffects.ck";
@import "./AudioWaveLevels.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

class Saturation extends AudioWaveEffect {
    fun int process(AudioBuffer audio) { return AudioWaveEffects.shape(audio,0,4.0); }
}
class GainEffect extends AudioWaveEffect {
    fun int process(AudioBuffer audio) { return AudioWaveLevels.gain(audio,0.5); }
}
class FailedEffect extends AudioWaveEffect {
    fun int process(AudioBuffer audio) { audio.clear(); return 0; }
}

AudioWaveChain chain;
Saturation saturation;
GainEffect attenuation;
FailedEffect failed;
AudioBuffer source,result;
check(source.importSamples(8000,1,[0.3,0.41,0.75]) && source.gain(2.0)==2.0 &&
      result.copyFrom(source) && result.sampleAt(1,0)==0.41 && result.gain()==2.0,
      "independent full-precision snapshot");
check(chain.add(saturation)==0 && chain.add(attenuation)==1 &&
      chain.render(source,result) && result.sampleAt(0,0)==0.5 &&
      source.sampleAt(0,0)==0.3 && !chain.render(source,source),"non-destructive chain");
check(chain.move(0,1) && chain.render(source,result) &&
      Math.fabs(result.sampleAt(0,0)-0.6)<0.00001,"reorder persistent effects");
check(chain.bypass(1,1) && chain.render(source,result) &&
      Math.fabs(result.sampleAt(0,0)-0.15)<0.00001,"bypass effect");
check(chain.add(failed)==2 && !chain.render(source,result) &&
      Math.fabs(result.sampleAt(0,0)-0.15)<0.00001,"failed stage leaves result intact");
check(source.saveBackup("wave-backup.wav") && !source.saveBackup("wave-backup.wav") &&
      source.setSample(1,0,0.0) && source.load("wave-backup.wav") &&
      source.sampleAt(1,0)==0.41 && source.gain()==1.0,"file backup and recovery");
