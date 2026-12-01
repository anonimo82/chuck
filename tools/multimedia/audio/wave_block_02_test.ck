@import "./AudioWaveMix.ck";
@import "./AudioWaveLevels.ck";
@import "./AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

class Ramp extends AudioWaveGenerator {
    fun float sample(int frame, int rate) { return frame $ float/rate; }
}

AudioBuffer source, right, result;
AudioWaveProject project;
project.create(8000);
project.addTrack(1,0) @=> AudioWaveTrack mono;
project.addTrack(2,0) @=> AudioWaveTrack stereo;
check(source.importSamples(8000,1,[0.25,0.5]) && right.importSamples(8000,2,[0.25,0.0]) &&
      mono.add(source,1,"mono")==0 && stereo.add(right,1,"stereo")==0 &&
      AudioWaveMix.render(project,2,result) && result.sampleAt(1,0)==0.5 &&
      result.sampleAt(1,1)==0.25 && result.sampleAt(0,0)==0.0 &&
      AudioWaveMix.render(project,1,result) && result.sampleAt(1,0)==0.375,"render mono and stereo");
KeyframeCurve envelope;
check(envelope.add(0.0,0.0,"linear") && envelope.add(1.0/8000,1.0,"linear") &&
      AudioWaveMix.envelope(source,envelope) && source.sampleAt(0,0)==0.0 &&
      source.sampleAt(1,0)==0.5,"keyframed envelope");
for(0=>int shape; shape<4; shape++)
    check(AudioWaveGenerator.tone(result,32,8000,shape,1000,0.5) &&
          result.frames()==32 && Math.fabs(result.peak()-0.5)<0.00001,"tone shape");
for(0=>int color; color<3; color++)
    check(AudioWaveGenerator.noise(result,128,8000,color,42) &&
          AudioWaveGenerator.noise(source,128,8000,color,42) &&
          result.sampleAt(80,0)==source.sampleAt(80,0) && result.peak()>0.0,"seeded noise");
check(AudioWaveGenerator.sweep(result,32,8000,2,200,600,0,1,1) &&
      result.sampleAt(0,0)==0.0 && Math.fabs(result.sampleAt(31,0))==1.0 &&
      AudioWaveGenerator.sweep(source,32,8000,2,200,600,0,1,0),"linear and logarithmic sweep");
check(AudioWaveGenerator.dtmf(result,8,8000,"12",4) && result.frames()==20 &&
      result.sampleAt(1,0)>0.1 && result.sampleAt(10,0)==0.0 &&
      !AudioWaveGenerator.dtmf(result,8,8000,"?",4),"DTMF and gaps");
check(AudioWaveGenerator.rhythm(result,null,8000,4,[1,0,1]) &&
      result.sampleAt(0,0)==1.0 && result.sampleAt(4,0)==0.0 &&
      result.sampleAt(8,0)==1.0,"click and silence");
Ramp ramp;
check(ramp.render(source,8,8000) &&
      AudioWaveGenerator.rhythm(result,source,8000,8,[0,1]) &&
      result.sampleAt(15,0)==source.sampleAt(7,0),"custom generator and rhythmic sample");
check(AudioWaveGenerator.percussion(result,256,8000,0,250,42) && result.peak()>0.1 &&
      AudioWaveGenerator.percussion(result,256,8000,1,150,42) && result.peak()>0.1,"pluck and drum");
check(source.importSamples(8000,2,[0.5,0.25,0.0,0.125]) &&
      AudioWaveLevels.gain(source,-1.0) && source.sampleAt(0,0)== -0.5 &&
      AudioWaveLevels.decibels(source,-6.020599913279624) &&
      Math.fabs(source.sampleAt(0,0)+0.25)<0.00001,"gain and polarity");
check(AudioWaveLevels.normalize(source,0.5,1,1) &&
      Math.fabs(source.sampleAt(0,0)+0.5)<0.00001 &&
      Math.fabs(source.sampleAt(0,1)+0.5)<0.00001 &&
      Math.fabs(AudioWaveLevels.rms(source)-0.5)<0.00001,"DC removal independent peaks and RMS");
check(AudioWaveGenerator.tone(result,48000,48000,0,997,0.5) &&
      Math.fabs(AudioWaveLevels.lufs(result)+9.03)<0.1 &&
      AudioWaveLevels.normalizeLoudness(result,-16.0) &&
      Math.fabs(AudioWaveLevels.lufs(result)+16.0)<0.01,"gated loudness and normalization");
check(result.convertChannels(2) &&
      Math.fabs(AudioWaveLevels.lufs(result)+12.98970004)<0.01 &&
      result.create(24000,48000,1) && AudioWaveLevels.lufs(result)< -1000.0,
      "stereo weighting and silence");
