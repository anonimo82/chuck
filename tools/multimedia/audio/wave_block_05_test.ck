@import "./AudioWaveCrossfade.ck";
@import "./AudioWaveEffects.ck";
@import "./AudioWaveVocoder.ck";
@import "./AudioWaveAnalysis.ck";
@import "./AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

AudioBuffer a,b,result;
AudioWaveClip left,right;
check(a.importSamples(8000,1,[0.25,0.25,0.25,0.25]) &&
      b.importSamples(8000,1,[0.5,0.5,0.5,0.5]) &&
      left.setRange(a,0,4,0,"a") && right.setRange(b,0,4,2,"b") &&
      AudioWaveCrossfade.clips(left,right,0,result) && result.frames()==6 &&
      result.sampleAt(2,0)==0.25 && result.sampleAt(3,0)==0.5,"clip overlap");
AudioWaveProject project;
project.create(8000);
project.addTrack(1,0) @=> AudioWaveTrack trackA;
project.addTrack(1,0) @=> AudioWaveTrack trackB;
check(trackA.add(a,0,"a")==0 && trackB.add(b,0,"b")==0 &&
      AudioWaveCrossfade.tracks(trackA,trackB,1,1,1,result) &&
      Math.fabs(result.sampleAt(2,0)-0.75*Math.sqrt(0.5))<0.00001,"equal-power track overlap");
check(a.importSamples(8000,1,[1.0,0.0,0.0,0.0]) &&
      AudioWaveEffects.delay(a,[2,3],[0.5,0.25],0.5,1.0,4) &&
      a.sampleAt(2,0)==0.5 && a.sampleAt(3,0)==0.25 && a.sampleAt(4,0)==0.25 &&
      a.sampleAt(6,0)==0.25,"multiple rhythmic delays and feedback");
check(a.importSamples(8000,1,[1.0,0.0]) && AudioWaveEffects.reverb(a,8,1.0,0.25,0.5,800) &&
      a.sampleAt(0,0)==0.5 && a.sampleAt(237,0)==0.0 &&
      a.sampleAt(246,0)==0.125 && a.sampleAt(484,0)>0.0,"reverb pre-delay and decay");
check(a.importSamples(8000,1,[0.25,0.5]) &&
      AudioWaveEffects.shape(a,0,4.0) && a.sampleAt(0,0)==1.0 &&
      AudioWaveEffects.shape(a,1,1.0) && a.sampleAt(0,0)<0.8 &&
      AudioWaveEffects.shape(a,2,1.0) && a.sampleAt(0,0)>0.9,"clipping saturation and shaping");
check(AudioWaveGenerator.tone(a,2048,8192,0,512,0.5) &&
      AudioWaveEffects.shape(a,2,2.0),"waveshaping harmonic source");
float magnitude[129], power[129], correlation[256], cepstrum[256];
check(a.analyzeSpectrum(0,512,256,0,magnitude) && magnitude[48]>0.05,"generated third harmonic");
check(AudioWaveGenerator.tone(a,2048,8192,0,1024,0.5) &&
      a.analyzeSpectrum(0,512,256,0,magnitude) && Math.fabs(magnitude[32]-0.5)<0.00001 &&
      a.analyzeSpectrum(0,512,256,1,power) && Math.fabs(power[32]-0.125)<0.00001,
      "FFT amplitude and power");
check(a.analyzeSpectrum(0,512,256,2,correlation) && correlation[0]==1.0 &&
      Math.fabs(correlation[8]-0.96875)<0.00001 &&
      a.analyzeSpectrum(0,512,256,3,cepstrum) && Math.fabs(cepstrum[1])<10.0,
      "autocorrelation and cepstrum");
check(AudioWaveEffects.modulate(a,1,3.0,200.0,1200.0,1.0) &&
      AudioWaveEffects.modulate(a,2,3.0,200.0,1200.0,1.0) &&
      a.peak()>0.0 && a.peak()<=1.0 &&
      Math.fabs(a.sampleAt(1025,0)-0.35355339)>0.01,"phaser and wah");
check(a.importSamples(8000,1,[1.0,1.0,1.0,1.0]) &&
      AudioWaveEffects.modulate(a,0,50.0,0.0,0.0,1.0) &&
      a.sampleAt(0,0)==0.5 && a.sampleAt(3,0)>0.5,"tremolo");
check(AudioWaveGenerator.tone(a,2048,8000,0,400,0.5) &&
      AudioWaveGenerator.tone(b,2048,8000,0,480,0.5) &&
      AudioWaveVocoder.render(a,b,result,8,100,3200,0.03) && result.peak()>0.01,
      "vocoder");
check(a.importSamples(8000,1,[-0.5,0.5,0.25,0.25]) &&
      AudioWaveAnalysis.statistics(a,0,0,2)[0]== -0.5 &&
      AudioWaveAnalysis.statistics(a,0,0,2)[1]==0.5 &&
      AudioWaveAnalysis.statistics(a,0,0,2)[2]==0.5 &&
      AudioWaveAnalysis.statistics(a,0,0,2)[3]==0.0 &&
      AudioWaveAnalysis.statistics(a,0,0,2)[4]==0.5,"statistics and DC");
check(Math.fabs(AudioWaveAnalysis.contrast(a,0,0,2,2,2)-6.0205999)<0.00001,"voice noise contrast");
check(AudioWaveGenerator.rhythm(a,null,8000,4000,[1,1,1,1]) &&
      AudioWaveAnalysis.attacks(a,0,100,0.09,1000).size()==4 &&
      AudioWaveAnalysis.beats(AudioWaveAnalysis.attacks(a,0,100,0.09,1000),a.frames(),8000)[3]==12000,
      "attack events and beat grid");
check(AudioWaveAnalysis.regions(a,100,0.5).size()==24 &&
      AudioWaveAnalysis.regions(a,100,0.5)[1]==100 &&
      AudioWaveAnalysis.regions(a,100,0.5)[5]==0,"active and silent regions");
