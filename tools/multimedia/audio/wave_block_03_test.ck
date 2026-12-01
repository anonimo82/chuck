@import "./AudioWaveDynamics.ck";
@import "./AudioWaveRepair.ck";
@import "./AudioWaveEqualizer.ck";
@import "./AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

AudioBuffer audio, control;
check(audio.importSamples(8000,1,[1.0,0.5,0.25]) &&
      AudioWaveDynamics.compress(audio,-12.0411998266,2.0,0.0,0.0,0.0,0.0) &&
      Math.fabs(audio.sampleAt(0,0)-0.5)<0.00001,"compress threshold and ratio");
check(audio.importSamples(8000,1,[0.25,1.0]) &&
      AudioWaveDynamics.compress(audio,-12.0411998266,2.0,0.01,0.01,6.0,3.0) &&
      audio.sampleAt(0,0)>0.25,"soft knee attack and makeup");
check(audio.importSamples(8000,1,[1.0,-0.75,0.1]) &&
      AudioWaveDynamics.limit(audio,-6.02059991328,0.02) && audio.peak()<=0.500001 &&
      audio.sampleAt(2,0)<0.1,"limiter output and release");
check(audio.importSamples(8000,1,[0.1,0.5]) &&
      AudioWaveDynamics.gate(audio,-6.1,20.0,0.0,0.0) &&
      Math.fabs(audio.sampleAt(0,0)-0.01)<0.00001 && audio.sampleAt(1,0)==0.5,"noise gate");
check(control.importSamples(8000,1,[1.0,0.0]) &&
      AudioWaveDynamics.duck(audio,control,-6.1,20.0,0.0,0.0) &&
      Math.fabs(audio.sampleAt(0,0)-0.001)<0.00001 && audio.sampleAt(1,0)==0.5,"sidechain duck");

float unity[129];
for(0=>int i; i<unity.size(); i++) 1.0=>unity[i];
check(AudioWaveGenerator.tone(audio,2048,8192,0,512,0.5) &&
      audio.applyFrequencyResponse(unity) && Math.fabs(audio.sampleAt(5,0)-0.46193977)<0.00001 &&
      !audio.applyFrequencyResponse([1.0,1.0]),"arbitrary response and identity");
for(0=>int family; family<3; family++) {
    check(AudioWaveGenerator.tone(audio,2048,8192,0,2048,0.5) &&
          AudioWaveEqualizer.filter(audio,256,0,family,4,512,0,family==2 ? 40.0 : 1.0) &&
          Math.fabs(audio.sampleAt(1025,0))<0.08,"low pass family");
}
check(AudioWaveGenerator.tone(audio,2048,8192,0,512,0.5) &&
      AudioWaveEqualizer.filter(audio,256,2,0,4,256,1024,0) &&
      Math.fabs(audio.sampleAt(1028,0))>0.45 &&
      AudioWaveEqualizer.filter(audio,256,3,0,4,256,1024,0) &&
      Math.fabs(audio.sampleAt(1028,0))<0.04,"band pass and band stop");
check(AudioWaveGenerator.tone(audio,2048,8192,0,128,0.5) &&
      AudioWaveEqualizer.filter(audio,256,1,0,4,512,0,0) &&
      Math.fabs(audio.sampleAt(1040,0))<0.03,"high pass");
check(AudioWaveGenerator.tone(audio,2048,8192,0,512,0.25) &&
      AudioWaveEqualizer.graphic(audio,256,[128.0,2048.0],[6.02059991328,6.02059991328]) &&
      Math.fabs(audio.sampleAt(1028,0)-0.5)<0.00001,"graphic EQ");
check(AudioWaveEqualizer.parametric(audio,256,0,512,-6.02059991328,1.0) &&
      Math.fabs(audio.sampleAt(1028,0)-0.25)<0.025 &&
      AudioWaveEqualizer.parametric(audio,256,1,1024,3.0,1.0) &&
      AudioWaveEqualizer.parametric(audio,256,2,1024,3.0,1.0),"parametric and shelving");
check(AudioWaveEqualizer.importResponse(audio,256,"audio-response.tsv") &&
      !AudioWaveEqualizer.importResponse(audio,256,"missing.tsv"),"response import");
float profile[129];
check(AudioWaveGenerator.tone(audio,2048,8192,0,512,0.5) &&
      audio.exportNoiseProfile(0,1024,profile) && profile[16]>0.0 &&
      audio.reduceNoise(profile,2.0,24.0,1) && Math.fabs(audio.sampleAt(1028,0))<0.1,
      "noise profile attenuation and smoothing");
check(audio.importSamples(8000,1,[0.1,0.1,1.0,-0.9,0.1,0.1]) &&
      AudioWaveRepair.declick(audio,0.5,2) && audio.sampleAt(2,0)==0.1 &&
      audio.sampleAt(3,0)==0.1,"declick and decrackle");
check(audio.importSamples(8000,1,[0.0,-1.0,-1.0,0.75]) &&
      AudioWaveRepair.interpolate(audio,1,2) && audio.sampleAt(1,0)==0.25 &&
      audio.sampleAt(2,0)==0.5,"repair discontinuity by interpolation");
