@import "./MediaTimelineVideo.ck";
@import "./MediaTimelineStems.ck";
@import "../audio/AudioWaveMastering.ck";
@import "../audio/AudioWaveAudit.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun int near(float a, float b, float error) { return Math.fabs(a-b)<error; }

AudioBuffer rhythm;
float bursts[16000];
for(0=>int beat; beat<4; beat++)
    for(0=>int i; i<100; i++) 0.6=>bursts[1000+4000*beat+i];
check(rhythm.importSamples(8000,1,bursts), "rhythm fixture");
AudioWaveAnalysis.attacks(rhythm,0,100,0.2,1000) @=> int attacks[];
check(attacks.size()==4 && attacks[0]==1000 && attacks[3]==13000, "attack grid");
AudioWaveAnalysis.rhythmicSegments(rhythm,0,100,0.2,1000) @=> int segments[];
check(segments.size()==10 && segments[0]==0 && segments[1]==1000 &&
      segments[2]==1000 && segments[3]==5000 && segments[9]==16000, "half-open rhythmic segmentation");
check(rhythm.normalize(0.5) && near(rhythm.peak(),0.5,0.00001), "raw sample peak normalization");
AudioWaveAudit.statistics(rhythm) @=> float totals[];
check(totals.size()==5 && near(totals[2],0.5,0.00001) &&
      near(totals[3],0.0125,0.00001), "per-channel statistics");

AudioBuffer master;
float tone[24000];
for(0=>int i; i<tone.size(); i++) 0.2*Math.sin(2*pi*1000*i/48000)=>tone[i];
check(master.importSamples(48000,1,tone) &&
      AudioWaveMastering.normalize(master,1,-6,-5) &&
      near(20*Math.log10(AudioWaveMeter.truePeak(master)),-6,0.001), "true peak normalization");
check(AudioWaveMastering.normalize(master,0,-18,-3) &&
      near(AudioWaveLevels.lufs(master),-18,0.01), "loudness normalization with true peak ceiling");
AudioBuffer before;
check(before.copyFrom(master) && !AudioWaveMastering.normalize(master,0,-8,-20) &&
      AudioWaveMeter.compare(master,before)==@(0,0,1), "unattainable ceiling preserves source");
check(master.save("ard-master.wav") && !master.save("ard-master.wav") &&
      AudioWaveAudit.verifyExport(master,"ard-master.wav",0.00007,0.00005) &&
      !AudioWaveAudit.verifyExport(master,"ard-master.wav",0,0) &&
      !AudioWaveAudit.verifyExport(rhythm,"ard-master.wav",1,1), "exclusive export and decoded verification");

MediaTimelineSession timeline;
MidiSequence asset, conductor;
check(timeline.create(8000,1,480,120.0) && asset.create(480,240.0) &&
      asset.addNote(0,0,480,0,69,100) && conductor.create(480,120.0) &&
      conductor.addTempo(480,60.0), "audio and MIDI timeline");
MediaMusicalTime map;
check(map.load(conductor) && timeline.addAudio(rhythm)==0 && timeline.addMidi(asset)==0 &&
      timeline.addTrack(1,0)==0 && timeline.addTrack(0,1)==1 &&
      timeline.addRegion(0,0,1000,0,100)==0 &&
      timeline.addRegion(1,0,0,480,480)==0, "source ranges at session positions");
AudioBuffer midi, mixed;
check(MediaTimelineBounce.midiTrack(timeline,1,map,midi) && midi.frames()==12000 &&
      midi.sampleAt(3900,0)==0 && Math.fabs(midi.sampleAt(4123,0))>0.02,
      "MIDI notes rendered at conductor tempo");
float misaligned[11];
0.125=>misaligned[0];
check(!asset.renderRegion(8000,0,480,480,[0,500000,480,1000000],misaligned) &&
      misaligned[0]==0.125, "native region rejects incorrect sample array without writing");
float midpoint[4000];
check(asset.renderRegion(8000,240,240,720,[0,500000,480,1000000],midpoint) &&
      Math.fabs(midpoint[123])>0.02, "note crossing the source trim resumes inside region");
check(MediaTimelineBounce.mix(timeline,[0,1],map,mixed) && mixed.frames()==12000 &&
      near(mixed.sampleAt(0,0),0.5,0.00001) &&
      near(mixed.sampleAt(4123,0),midi.sampleAt(4123,0),0.00001), "offline timeline mix");
check(!MediaTimelineBounce.mix(timeline,[0,0],map,mixed) &&
      mixed.frames()==12000 && mixed.sampleAt(0,0)==0.5, "invalid render preserves destination");

Gain live=>blackhole;
now=>time begin;
check(MediaTimelineBounce.play(timeline,[0],map,begin+2::ms,[live $ UGen]) &&
      near((now-begin)/second,0.0145,0.0001), "sample-clock playback of prepared mix");

VideoWriter fixture;
check(fixture.open("ard-picture.mkv",2,2,3), "video fixture open");
int pixels[16];
for(0=>int i; i<4; i++) 255=>pixels[i*4+3];
for(0=>int frame; frame<6; frame++) {
    40*frame=>pixels[0];
    if(!fixture.appendFrame(pixels)) { <<< "FAIL", "fixture frame" >>>; me.exit(); }
}
check(fixture.finish(), "video fixture finish");
MediaTimelineVideo video;
check(video.bind(timeline,"ard-picture.mkv",400) &&
      video.sampleAt(0.5)==4400 && near(video.fps,3.0,0.01), "video associated with session sample offset");
check(video.writeSession("ard-session.mkv",[0,1],map) &&
      !video.writeSession("ard-session.mkv",[0,1],map), "session picture with exclusive AV export");
MediaTimelineVideo rendered;
AudioBuffer decoded;
check(rendered.bind(timeline,"ard-session.mkv",0) && rendered.decodedAudio(0,decoded) &&
      decoded.frames()==16000 && decoded.sampleAt(0,0)==0 &&
      near(decoded.sampleAt(3723,0),mixed.sampleAt(4123,0),0.00007),
      "decoded video PCM matches session MIDI position");
check(rendered.extract("ard-extracted.wav",0) &&
      AudioWaveAudit.verifyExport(decoded,"ard-extracted.wav",0,0), "extract and compare soundtrack packets");
check(video.muxFinal("ard-extracted.wav","ard-final.mkv") &&
      VideoIO.audioTracks("ard-final.mkv")==1 &&
      !video.muxFinal("ard-extracted.wav","ard-final.mkv"), "mux definitive track without overwrite");

AudioBuffer dub, dubbing;
check(dub.importSamples(8000,1,[0.25,0.25,0.25]) &&
      video.write("ard-dub.mkv",null,0,dub,2667,1) &&
      rendered.bind(timeline,"ard-dub.mkv",0) && rendered.decodedAudio(0,dubbing) &&
      dubbing.sampleAt(2666,0)==0 && near(dubbing.sampleAt(2667,0),0.25,0.00007),
      "dub starts at rounded video-frame boundary");
check(video.write("ard-overlay.mkv",decoded,0.5,dub,3723,0.5) &&
      rendered.bind(timeline,"ard-overlay.mkv",0) && rendered.decodedAudio(0,dubbing) &&
      near(dubbing.sampleAt(3723,0),0.5*decoded.sampleAt(4123,0)+0.125,0.00007),
      "overlaid audio aligns with source and session offsets");
VideoClip image;
check(image.load("ard-overlay.mkv") && image.next()==1 && image.exportPixels(pixels) &&
      pixels[0]==40 && near(image.timeSeconds(),1.0/3.0,0.001), "source picture and frame timing preserved");

MediaTimelineMixer mixer;
check(mixer.add(0)==0 && mixer.add(2)==1 && mixer.add(3)==2 &&
      mixer.connect(0,0,1,0,1,1.0)>=0 && mixer.connect(1,0,2,0,1,0.5)>=0,
      "track subgroup and master routes");
Step signal=>mixer.at(0).input[0];
0.5=>signal.next;
mixer.refresh();
MediaTimelineStems stems;
check(stems.capture(mixer,[0,1,2],[1,1,2],now+2::samp,8) &&
      stems.stems.size()==3 && stems.stems[2].channels()==2 &&
      stems.stems[0].frames()==8 && near(stems.stems[0].sampleAt(0,0),0.5,0.00001) &&
      near(stems.stems[1].sampleAt(0,0),0.5,0.00001) &&
      near(stems.stems[2].sampleAt(0,0),0.25,0.00001),
      "simultaneous track group and bus capture");
check(!stems.capture(mixer,[0,0],[1,1],now,8) && stems.stems.size()==3 &&
      stems.save(0,"ard") && stems.save(1,"ard") && stems.save(2,"ard") &&
      !stems.save(2,"ard") && AudioWaveAudit.verifyExport(stems.stems[2],"ard-bus-2.wav",0.00007,0.00005),
      "stable stem names and exclusive export");
