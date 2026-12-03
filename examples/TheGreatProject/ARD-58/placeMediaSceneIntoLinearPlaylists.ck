// ARD-58.02: place Media Scene Into Linear Playlists.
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
check(MediaClipLauncher.placeFollow([audioCue,midiCue],map,1920,0,[2,1],
      [[0.0,1.0,0.0],[0.0,0.0,1.0]],[0.1,0.2]),"repeat first cue and chain the second");
<<< "audio sample position and MIDI tick",session.tracks[0].selected().at(0).start,
    session.tracks[1].selected().at(0).start >>>;
