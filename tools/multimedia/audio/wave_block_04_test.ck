@import "./AudioWaveRestoration.ck";
@import "./AudioWaveRepair.ck";
@import "./AudioWaveTime.ck";
@import "./AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun float crossings(AudioBuffer source, int first, int end) {
    0 => int count;
    for(first => int i; i<end; i++)
        if(source.sampleAt(i-1,0)<=0.0 && source.sampleAt(i,0)>0.0) count++;
    return count*source.sampleRate() $ float/(end-first);
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,-0.5,-0.5,0.75]) &&
      AudioWaveRepair.interpolate(audio,1,2) && audio.sampleAt(1,0)==0.25 &&
      audio.sampleAt(2,0)==0.5,"reconstruct short interval");
check(audio.importSamples(8000,1,[0.0,0.5,1.0,1.0,0.5,0.0]) &&
      AudioWaveRestoration.clipping(audio,0.99).size()==2 &&
      AudioWaveRestoration.clipping(audio,0.99)[0]==2 &&
      AudioWaveRestoration.repairClipping(audio,0.99,4) &&
      audio.peak()<0.9 && audio.sampleAt(2,0)>0.7,"detect and estimate saturated peaks");
check(AudioWaveGenerator.tone(audio,8000,8000,0,50,0.5) &&
      AudioWaveRestoration.notch(audio,50,8,3) &&
      Math.fabs(audio.sampleAt(7940,0))<0.015,"hum and harmonic notch");
check(AudioWaveGenerator.tone(audio,8000,16000,0,5000,0.5) &&
      AudioWaveRestoration.deEss(audio,3000,7000,0.015,0.9) &&
      Math.fabs(audio.sampleAt(7996,0))<0.49 && Math.fabs(audio.sampleAt(7996,0))>0.15,
      "selective sibilant attenuation");
check(AudioWaveGenerator.tone(audio,8000,8000,0,200,0.5) &&
      audio.timePitch(1.0,1.0,1.5,1.5) && audio.frames()==8000 &&
      Math.fabs(crossings(audio,800,4000)-300.0)<8.0,"pitch without duration change");
check(AudioWaveGenerator.tone(audio,8000,8000,0,200,0.5) &&
      audio.timePitch(1.5,1.5,1.0,1.0) && audio.frames()==5333 &&
      Math.fabs(crossings(audio,800,4000)-200.0)<8.0,"tempo without pitch change");
check(AudioWaveGenerator.tone(audio,8000,8000,0,200,0.5) &&
      audio.changeSpeed(2.0) && audio.frames()==4000 &&
      Math.fabs(crossings(audio,800,3200)-400.0)<8.0,"coupled speed and pitch");
check(AudioWaveGenerator.tone(audio,8000,8000,0,200,0.5) &&
      audio.timePitch(0.75,1.25,1.0,1.0) && audio.frames()==8000 &&
      Math.fabs(crossings(audio,800,4000)-200.0)<8.0,"progressive tempo");
check(AudioWaveGenerator.tone(audio,8000,8000,0,200,0.5) &&
      audio.timePitch(1.0,1.0,0.75,1.5) && audio.frames()==8000 &&
      crossings(audio,4400,6400)>crossings(audio,400,2400)+40.0,"progressive pitch");
check(audio.importSamples(8000,1,[0.25,0.5]) && audio.reverse() &&
      AudioWaveTime.repeatBuffer(audio,3) && audio.frames()==6 &&
      audio.sampleAt(4,0)==0.5 && audio.sampleAt(5,0)==0.25 &&
      audio.resample(16000) && audio.frames()==12 && audio.sampleRate()==16000,"reverse repeat and resample");
check(audio.importSamples(8000,1,[1.0,1.0,1.0,1.0,1.0,1.0]) &&
      AudioWaveTime.fade(audio,0,3,1,0) && audio.sampleAt(0,0)==0.0 &&
      audio.sampleAt(1,0)==0.5 && AudioWaveTime.fade(audio,3,3,0,2) &&
      Math.fabs(audio.sampleAt(4,0)-0.70710678)<0.00001 && audio.sampleAt(5,0)==0.0,
      "fade in and equal-power fade out");
