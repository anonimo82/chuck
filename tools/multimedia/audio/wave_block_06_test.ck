@import "./AudioWaveExport.ck";
@import "./AudioWaveGenerator.ck";
@import "./AudioWaveSpectral.ck";
@import "./AudioWaveRecording.ck";
@import "./AudioWavePlayback.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

AudioBuffer a,b;
check(a.importSamples(8000,2,[0.25,0.5,-0.25,-0.5]) &&
      AudioWaveExport.samples(a,0,2,"wave-samples.tsv") &&
      !AudioWaveExport.samples(a,0,2,"wave-samples.tsv"),"sample export and no overwrite");
check(AudioWaveExport.markers([0,5],"wave-markers.tsv") &&
      AudioWaveExport.intervals([0,2,4,8],"wave-ranges.tsv") &&
      !AudioWaveExport.intervals([8,4],"wave-invalid.tsv") &&
      AudioIO.writeNumericTable("wave-numeric.tsv",2,[1.5,2.25]),"marker interval and numeric exports");
check(AudioWaveGenerator.tone(a,2048,8192,0,512,0.5) &&
      AudioWaveSpectral.map(a,0,256,2,2,129,0.0).size()==258 &&
      Math.fabs(AudioWaveSpectral.map(a,0,256,2,2,129,0.0)[16]-0.5)<0.00001 &&
      AudioWaveSpectral.map(a,0,256,1,1,4,512.0)[0]>0.49,"windowed linear and log spectra");
check(AudioWaveSpectral.edit(a,256,1,4,[0.0,1024.0,256.0,768.0,0.0]) &&
      Math.fabs(a.sampleAt(516,0))<0.015 &&
      Math.fabs(a.sampleAt(1540,0)-0.5)<0.00001,"spectral region deletion");
check(AudioWaveSpectral.edit(a,256,0,2,[1024.0,2048.0,256.0,768.0,0.5]) &&
      Math.fabs(a.sampleAt(1540,0)-0.25)<0.005 &&
      AudioWaveSpectral.edit(a,256,1,4,[1024.0,2048.0,256.0,768.0,2.0]) &&
      Math.fabs(a.sampleAt(1540,0)-0.5)<0.01,"spectral attenuation and amplification");
check(AudioWaveSpectral.edit(a,256,2,4,[0.0,2048.0,0.0,4096.0,1.0]) &&
      Math.fabs(a.sampleAt(1540,0)-0.5)<0.01 &&
      !AudioWaveSpectral.edit(a,256,0,3,[0.0,2048.0,0.0,4096.0,1.0]),
      "phase-preserving overlap-add");
Step left,right,aux;
0.25 => left.next; -0.5 => right.next; 0.125 => aux.next;
now => time start;
check(AudioWaveRecording.capture([left $ UGen,right $ UGen,aux $ UGen],start+4::samp,8,0.4,0,b) &&
      now==start+12::samp && b.channels()==3 && b.frames()==8 &&
      b.sampleAt(0,0)==0.25 && b.sampleAt(0,1)== -0.5 && b.sampleAt(0,2)==0.125,
      "scheduled multichannel capture and source routing");
check(AudioWaveRecording.capture([right $ UGen],now,2,0.4,0,b) &&
      b.channels()==1 && b.sampleAt(0,0)== -0.5 &&
      AudioWaveRecording.capture([left $ UGen,right $ UGen],now,3,0.0,0,b) &&
      b.channels()==2 && b.frames()==3,"mono and stereo capture");
check(!AudioWaveRecording.capture([aux $ UGen],now,2,0.5,2,b) &&
      b.channels()==2 && b.frames()==3,"threshold timeout preserves capture");
Gain bus;
int played;
fun void play() {
    AudioWavePlayback.play(b,0,3,2.0,2,1,[bus $ UGen]) => played;
}
spork ~ play();
check(AudioWaveRecording.capture([bus $ UGen],now,4,0.1,0,a) &&
      a.sampleAt(0,0)== -0.5 && a.sampleAt(3,0)== -0.5,"isolated looping playback at speed");
samp=>now;
check(played,"playback completion");
check(a.importSamples(8000,1,[0.0,0.0,0.0]) && b.importSamples(8000,1,[0.0,0.5,0.25]) &&
      AudioWaveRecording.latency(b,0,0,0.4)==1 &&
      AudioWaveRecording.overdub(a,b,1,1,1.0,a) &&
      a.sampleAt(1,0)==0.5 && a.sampleAt(2,0)==0.25,"latency and aligned overdub");
["wave.wav","wave.aiff","wave.au"] @=> string formats[];
for(auto path : formats)
    check(a.save(path) && b.load(path) && b.sampleRate()==8000 &&
          Math.fabs(b.sampleAt(1,0)-0.5)<0.0001,"PCM file round trip");
