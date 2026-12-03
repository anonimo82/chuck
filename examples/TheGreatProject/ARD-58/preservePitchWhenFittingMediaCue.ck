// ARD-58.03: preserve Pitch When Fitting Media Cue.
@import "../../../tools/multimedia/midi/MediaClipLauncher.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
MediaMusicalTime map;
check(seq.create(480,120.0) && seq.addNote(0,0,480,0,60,90) && map.load(seq),"create a 120 BPM map");
MediaTimelineSession session;
AudioBuffer audio;
float samples[4000];
for(0=>int index;index<samples.size();index++) 0.3*Math.sin(2*pi*440*index/8000)=>samples[index];
check(audio.importSamples(8000,1,samples) &&
      session.create(8000,1,480,120.0) && session.addAudio(audio)==0 &&
      session.addMidi(seq)==0 && session.addTrack(1,0)==0 && session.addTrack(0,1)==1,
      "create two tracks and source assets");
MediaClipCue audioCue,midiCue;
check(audioCue.bind(session,0,0,0,4000,240) && midiCue.bind(session,1,0,0,480,480),"bind reusable cues");
check(MediaClipLauncher.placeScene([audioCue,midiCue],map,480,2),"place two repetitions on both tracks");
AudioBuffer stretched;
session.audio[session.tracks[0].selected().at(0).source] @=> stretched;
float bins[129];
check(stretched.exportSpectralFrame(0,1000,256,1,bins) &&
      bins[14]>bins[7] && bins[14]>bins[28],"confirm the A4 bin remains dominant");
<<< "spectral bin near 440 Hz",bins[14] >>>;
