// ARD-67.02: render Midi At Video Session Tempo.
@import "../../../tools/multimedia/midi/MediaTimelineVideo.ck";
@import "../../../tools/multimedia/audio/AudioWaveAudit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaTimelineSession timeline;
check(timeline.create(8000,1,480,120),"build a timeline at 8 kHz");
MidiSequence notes, conductor;
check(notes.create(480,240) && notes.addNote(0,0,480,0,69,100) &&
      conductor.create(480,120) && conductor.addTempo(480,60),"construct MIDI and tempo map");
MediaMusicalTime map;
check(map.load(conductor) && timeline.addMidi(notes)==0 && timeline.addTrack(0,1)==0 &&
      timeline.addRegion(0,0,0,480,480)==0,"place MIDI at tick 480");
AudioBuffer pcm;
check(MediaTimelineBounce.midiTrack(timeline,0,map,pcm),"render MIDI at the conductor tempo");
<<< "output frame count and sample at tick 480 plus 123 samples",pcm.frames(),pcm.sampleAt(4123,0) >>>;
