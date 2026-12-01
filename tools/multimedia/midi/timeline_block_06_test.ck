@import "./MediaTimecode.ck";
@import "./MediaClipLauncher.ck";
@import "../audio/AudioWaveLevels.ck";
@import "../audio/AudioWaveMeter.ck";
@import "../audio/AudioWaveRecording.ck";
@import "../audio/AudioPathAlignment.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun int near(float a, float b, float error) { return Math.fabs(a-b)<error; }

MidiSequence seq;
MediaMusicalTime map;
check(seq.create(480,120.0) && seq.addNote(0,0,480,0,60,90) && map.load(seq), "clip and time fixture");
MediaMidiClock clock;
check(MediaMidiClock.play(map,2,clock) && clock.pulses==48 && !clock.running &&
      near(clock.bpm,120,0.2), "MIDI Clock transmission and receive tempo");
check(MediaMidiClock.sendStatus(clock,0xf2,2,1) && MediaMidiClock.sendStatus(clock,0xfb,0,0) &&
      MediaMidiClock.sendStatus(clock,0xf8,0,0) && clock.pulses==781 && clock.running,
      "song position and continue");

class TimecodeSink extends MediaMidiEndpoint {
    MediaTimecode decoder;
    int seen;
    fun int receive(MidiMsg msg) {
        if(msg.data1!=0xf1 || decoder.quarterFrame(msg.data2)<0) return 0;
        seen++;
        return 1;
    }
}
TimecodeSink tcSink;
@(12,34,56,20)=>vec4 stamp;
check(MediaTimecode.sendQuarterFrames(stamp,1,tcSink) && tcSink.seen==8 &&
      tcSink.decoder.rate==1 && tcSink.decoder.label==stamp, "scheduled MTC quarter frames");
MediaTimecode tc;
MediaTimecode.quarterFrames(stamp,3) @=> int words[];
for(7=>int i; i>=0; i--) tc.quarterFrame(words[i]);
check(tc.direction==-1 && tc.rate==3 && tc.label==stamp, "reverse MTC quarter frames");
check(tc.readFullFrame(MediaTimecode.fullFrame(9,stamp,2),9) && tc.rate==2 &&
      tc.label==stamp && !tc.readFullFrame(MediaTimecode.fullFrame(8,stamp,2),9) &&
      !MediaTimecode.valid(@(0,1,0,1),2), "MTC full frame and drop frame bounds");
check(MediaTimecode.readMachineCommand(MediaTimecode.machineCommand(127,2),10)==2 &&
      MediaTimecode.readMachineCommand(MediaTimecode.machineCommand(8,1),9)==-1, "MMC device and command");
AudioBuffer ltc;
check(MediaTimecode.encodeLtc(stamp,1,48000,ltc) && ltc.frames()==1920 &&
      tc.decodeLtc(ltc,1) && tc.label==stamp && !tc.decodeLtc(ltc,0), "LTC biphase audio");
check(MediaTimecode.encodeLtc(stamp,2,48000,ltc) && tc.decodeLtc(ltc,2) &&
      tc.label==stamp, "LTC drop-frame flag");
float stream[ltc.frames()+73];
for(0=>int i; i<ltc.frames(); i++) ltc.sampleAt(i,0)=>stream[i+73];
AudioBuffer staggered;
check(staggered.importSamples(48000,1,stream) && tc.scanLtc(staggered,2,0,74)==73 &&
      tc.label==stamp, "find LTC in a non-aligned buffer");


Impulse pulse;
Delay hardware;
Gain aligned=>blackhole;
3::samp=>hardware.delay;
pulse=>hardware;
AudioPathAlignment alignment;
check(alignment.connect([pulse $ UGen,hardware $ UGen],[aligned $ UGen,aligned $ UGen],[0,3]),
      "path compensation configured");
1.0=>pulse.next;
4::samp=>now;
check(near(aligned.last(),2.0,0.0001), "path impulses align");
alignment.disconnect();
AudioBuffer take, base, mixed;
check(take.importSamples(48000,1,[0.0,0.0,0.5,0.0]) &&
      base.importSamples(48000,1,[0.0,0.0,0.0,0.0]) &&
      AudioWaveRecording.latency(take,0,0,0.25)==2 &&
      AudioWaveRecording.overdub(base,take,1,2,1.0,mixed) &&
      near(mixed.sampleAt(1,0),0.5,0.0001), "recorded offset compensation");

MediaTimelineSession session;
float samples[4000];
for(0=>int i; i<samples.size(); i++) 0.3*Math.sin(2*pi*440*i/8000)=>samples[i];
AudioBuffer audio;
check(audio.importSamples(8000,1,samples) &&
      session.create(8000,1,480,120.0) && session.addAudio(audio)==0 &&
      session.addMidi(seq)==0 && session.addTrack(1,0)==0 && session.addTrack(0,1)==1,
      "audio and MIDI assets");
MediaClipCue audioCue, midiCue;
check(audioCue.bind(session,0,0,0,4000,240) && midiCue.bind(session,1,0,0,480,480),
      "reusable audio and MIDI cues");
check(near(MediaClipLauncher.launchTick(map,0.1,1,1),480,0.001) &&
      near(MediaClipLauncher.launchTick(map,0.1,2,1),1920,0.001) &&
      near(MediaClipLauncher.launchTick(map,0.1,3,4),120,0.001), "beat bar and subdivision launch grid");
check(MediaClipLauncher.placeScene([audioCue,midiCue],map,480,2) &&
      session.tracks[0].selected().at(0).start==4000 &&
      session.tracks[0].selected().at(0).length==2000 &&
      session.tracks[1].selected().at(0).start==480 &&
      session.tracks[1].selected().at(1).start==960 &&
      audio.frames()==4000, "scene repeat and non-destructive linear placement");
session.audio.size()=>int assets;
check(!MediaClipLauncher.placeScene([audioCue,midiCue],map,268435100,1) &&
      session.audio.size()==assets && session.tracks[0].selected().regions.size()==2,
      "failed scene placement rolls back");
check(MediaClipLauncher.follow([5],[1.0],0.1)==5 &&
      MediaClipLauncher.follow([1,-1],[1.0,3.0],0.2)==1 &&
      MediaClipLauncher.follow([1,-1],[1.0,3.0],0.3)==-1, "chain stop and weighted follow");
check(MediaClipLauncher.placeFollow([audioCue,midiCue],map,1920,0,[2,1],
      [[0.0,1.0,0.0],[0.0,0.0,1.0]],[0.1,0.2]) &&
      session.tracks[0].selected().at(2).start==16000 &&
      session.tracks[1].selected().at(2).start==2400, "follow repeats, chains, and stops");
session.audio.size()=>int beforeAssets;
session.tracks[0].selected().regions.size()=>int beforeRegions;
479=>midiCue.length;
check(!MediaClipLauncher.placeFollow([audioCue,midiCue],map,3840,0,[1,1],
      [[0.0,1.0,0.0],[0.0,0.0,1.0]],[0.1,0.2]) &&
      session.audio.size()==beforeAssets &&
      session.tracks[0].selected().regions.size()==beforeRegions, "failed follow plan rolls back");
480=>midiCue.length;

AudioBuffer stretched;
session.audio[session.tracks[0].selected().at(0).source] @=> stretched;
float bins[129];
check(stretched.exportSpectralFrame(0,1000,256,1,bins) &&
      bins[14]>bins[7] && bins[14]>bins[28], "tempo fit retains pitch");

class NoteSink extends MediaMidiEndpoint {
    int on;
    int off;
    fun int receive(MidiMsg msg) {
        if(msg.data1==0x90) on++;
        if(msg.data1==0x80) off++;
        return 1;
    }
}
NoteSink notes;
check(midiCue.playMidi(map,0,now,notes) && notes.on==1 && notes.off==1,
      "MIDI cue playback and note release");
Gain sink=>blackhole;
[[sink $ UGen],[sink $ UGen]] @=> UGen outputs[][];
[notes $ MediaMidiEndpoint,notes $ MediaMidiEndpoint] @=> MediaMidiEndpoint endpoints[];
check(MediaClipLauncher.playScene([audioCue,midiCue],map,0,now+5::ms,outputs,endpoints) &&
      notes.on==2 && notes.off==2, "mixed live scene");
fun void stopCue() {
    10::ms=>now;
    midiCue.stop();
}
spork ~ stopCue();
check(!midiCue.playMidi(map,0,now,notes) && notes.on==3 && notes.off==3, "stopped MIDI cue releases note");

AudioWaveMeter meter;
check(meter.update(1.0,0.01,0.5) && near(meter.ppm,0.8,0.001) &&
      meter.update(0.1,0.1,0.5) && meter.peakHold==1.0 &&
      meter.update(0.1,0.41,0.5) && meter.peakHold==0.1 &&
      near(meter.vu,0.1,0.01), "peak hold VU and PPM dynamics");
AudioBuffer inter;
float clipped[32];
for(0=>int i; i<clipped.size(); i++) 0.7*Math.sin(pi*i/2+pi/4)=>clipped[i];
check(inter.importSamples(48000,1,clipped) && inter.peak()<0.5 &&
      AudioWaveMeter.truePeak(inter)>0.65, "intersample peak");
check(near(AudioWaveLevels.rms(audio),0.3/Math.sqrt(2.0),0.001) &&
      AudioWaveMeter.compare(audio,audio)==@(0,0,1) &&
      AudioWaveMeter.compare(audio,inter).x==-1, "RMS and signal comparison");

float levels[384000];
for(0=>int i; i<levels.size(); i++)
    (i<192000 ? 0.05 : 0.25)*Math.sin(2*pi*1000*i/48000)=>levels[i];
AudioBuffer loudness;
check(loudness.importSamples(48000,1,levels), "loudness fixture");
AudioWaveLevels.loudnessWindows(loudness,4) @=> float shortWindows[];
AudioWaveLevels.loudnessWindows(loudness,30) @=> float longWindows[];
check(shortWindows.size()==77 && longWindows.size()==51 &&
      near(shortWindows[76]-shortWindows[0],20*Math.log10(5),0.01) &&
      near(longWindows[50]-longWindows[0],20*Math.log10(5),0.01), "momentary and short-term loudness");
check(AudioWaveLevels.loudnessRange(loudness)>12.5 &&
      AudioWaveLevels.lufs(loudness)>shortWindows[0], "loudness range and integrated gating");

int pixels[2*129*4];
SinOsc oscillator=>FFT fft=>blackhole;
256=>fft.size;
440=>oscillator.freq;
256::samp=>now;
check(fft.upchuck()!=null && audio.exportSpectrogram(0,2,256,-80,pixels), "native FFT and spectrogram reuse");
