@import "./MediaTimelineExchange.ck";
@import "./MediaTimelineControl.ck";
@import "./MediaMusicalTime.ck";
@import "../audio/AudioWaveAudit.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun int near(float a, float b, float error) { return Math.fabs(a-b)<error; }

AudioBuffer silence;
float zeros[8192];
check(silence.importSamples(48000,1,zeros) &&
      silence.savePcm("ard-silence.wav",16,-1) &&
      silence.savePcm("ard-dither.wav",16,42) &&
      silence.savePcm("ard-dither-repeat.wav",16,42), "native PCM and seeded TPDF");
AudioBuffer plain, dithered, repeated;
check(plain.load("ard-silence.wav") && dithered.load("ard-dither.wav") &&
      repeated.load("ard-dither-repeat.wav") && plain.peak()==0 &&
      AudioWaveMeter.compare(dithered,repeated)==@(0,0,1), "silence and deterministic dither");
int altered;
for(0=>int i; i<dithered.frames(); i++) if(dithered.sampleAt(i,0)!=0) altered++;
check(altered>1800 && altered<2300 && near(dithered.peak(),1.0/32768,1e-8) &&
      silence.peak()==0, "TPDF level and source preservation");
check(!silence.savePcm("ard-dither.wav",16,44) &&
      !silence.savePcm("ard-invalid.wav",32,7) && !silence.savePcm("ard-invalid.ogg",16,-1),
      "PCM export rejects overwrite and inapplicable options");

AudioBuffer source, rendered;
float tone[1024];
for(0=>int i; i<tone.size(); i++) 0.4=>tone[i];
check(source.importSamples(8000,1,tone), "audio asset fixture");
AudioWaveFileExport setting;
16000=>setting.sampleRate;
24=>setting.bits;
77=>setting.ditherSeed;
0=>setting.normalization;
-6.0=>setting.targetDb;
check(setting.write(source,16,128,"ard-range.flac") &&
      rendered.load("ard-range.flac") && rendered.sampleRate()==16000 &&
      rendered.frames()==256 && near(rendered.peak(),Math.pow(10,-0.3),0.00001) &&
      source.frames()==1024 && near(source.peak(),0.4,0.00001), "render interval resample and normalize to FLAC");
0=>setting.sampleRate;
-1=>setting.normalization=>setting.ditherSeed;
check(setting.write(source,0,1024,"ard-asset.wav") &&
      AudioWaveAudit.verifyExport(source,"ard-asset.wav",0.000001,0.000001), "WAV asset exchange");

MidiSequence seq, excerpt;
check(seq.create(480,100.0) && seq.addTempo(300,120.0) &&
      seq.addEvent(0,0,[0xff,0x58,4,3,2,24,8]) &&
      seq.addNote(0,0,240,0,60,90) && seq.addNote(0,360,240,0,62,80) &&
      seq.addCC(0,1,0,0,2) && seq.addCC(0,2,0,32,3) &&
      seq.addProgram(0,120,0,11) && seq.save("ard-asset.mid"), "SMF asset fixture");
check(excerpt.copyRangeFrom(seq,120,360) && excerpt.notes(0)==2 &&
      excerpt.noteLength(0,0)==120 && excerpt.noteLength(0,1)==120 &&
      excerpt.tickAt(0,excerpt.events(0)-1)==360 &&
      !excerpt.copyRangeFrom(seq,120,600) && excerpt.notes(0)==2 &&
      seq.noteLength(0,0)==240, "MIDI interval trims paired notes and retains length");
check(excerpt.byteAt(0,2,0)==0xb0 && excerpt.byteAt(0,2,1)==0 &&
      excerpt.byteAt(0,3,1)==32 && excerpt.byteAt(0,4,0)==0xc0 &&
      excerpt.byteAt(0,5,0)==0x90 && excerpt.tickAt(0,5)==0,
      "bank and program precede rearticulated note");
MediaMusicalTime croppedMap;
check(croppedMap.load(excerpt) && near(croppedMap.secondsAt(180),0.225,0.000001) &&
      near(croppedMap.secondsAt(360),0.4125,0.000001) &&
      near(croppedMap.tickAtBar(1,0),1440,0.000001), "MIDI tempo and meter context");

MediaTimelineSession timeline;
check(timeline.create(8000,1,480,120.0) &&
      MediaTimelineExchange.importAudio(timeline,"ard-range.flac",0)==-1 &&
      MediaTimelineExchange.importAudio(timeline,"ard-range.flac",1)==0 &&
      MediaTimelineExchange.importAudio(timeline,"ard-asset.wav",0)==1 &&
      MediaTimelineExchange.importMidi(timeline,"ard-asset.mid")==0 &&
      timeline.audio[0].frames()==128 && timeline.sequences[0].notes(0)==2, "import audio and MIDI assets");

MediaTimelineControl control;
check(control.bind(timeline) &&
      control.apply([[0,1,0],[0,0,1],[1,0,1,100,800,16],[1,1,0,120,960,360]]) &&
      timeline.tracks.size()==2 && control.revision==1, "programmatic transactional batch");
check(!control.apply([[2,0,0,900],[3,1,99]]) && control.revision==1 &&
      timeline.tracks[0].selected().at(0).start==800, "batch rollback");

timeline.tracks[0].selected().at(0) @=> MediaTimelineRegion region;
0.5=>region.gain;
2=>region.fadeIn;
check(MediaTimelineExchange.exportRegion(timeline,0,0,"ard-region.wav",setting) &&
      rendered.load("ard-region.wav") && rendered.frames()==16 && rendered.sampleAt(0,0)==0 &&
      near(rendered.sampleAt(5,0),0.2,0.000001) && region.start==800,
      "audio region export bakes fade and gain at local zero");
MidiSequence exchanged;
check(MediaTimelineExchange.exportRegion(timeline,1,0,"ard-region.mid",null) &&
      exchanged.load("ard-region.mid") && exchanged.notes(0)==2 &&
      exchanged.noteLength(0,0)==120 && exchanged.tickAt(0,exchanged.events(0)-1)==360 &&
      !MediaTimelineExchange.exportRegion(timeline,1,0,"ard-region.mid",null),
      "structured MIDI export round trip and exclusive creation");

int signaled;
time notifiedAt;
fun void watch() {
    control.changed=>now;
    control.revision=>signaled;
    now=>notifiedAt;
}
int scheduled[][]; [[2,0,0,1000]] @=> scheduled;
fun void mutate() { 1::samp=>now; 1400=>scheduled[0][3]; }
spork ~ watch();
spork ~ mutate();
now+4::samp=>time deadline;
check(control.schedule(deadline,scheduled) && now==deadline &&
      timeline.tracks[0].selected().at(0).start==1000, "scheduled batch snapshots arguments");
samp=>now;
check(signaled==2 && notifiedAt==deadline && control.revision==2, "native event signals committed changes");

OscIn input;
0=>input.port;
input.addAddress("/timeline/region/move, iii");
while(input.port()<1) 1::ms=>now;
OscOut sender;
sender.dest("127.0.0.1",input.port());
fun void transmit() {
    while(true) {
        sender.start("/timeline/region/move");
        sender.add(0).add(0).add(1200);
        sender.send();
        10::ms=>now;
    }
}
spork ~ transmit() @=> Shred request;
input=>now;
check(control.poll(input,1)==1 && control.revision==3 &&
      timeline.tracks[0].selected().at(0).start==1200, "typed remote command over OSC loopback");
Machine.remove(request.id());
