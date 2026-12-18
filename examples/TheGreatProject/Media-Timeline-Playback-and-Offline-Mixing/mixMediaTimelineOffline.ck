// ARD-70.02: mix Media Timeline Offline.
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
AudioBuffer source, result;
check(source.importSamples(8000,1,[0.2,0.4,0.2,0.0]) && timeline.addAudio(source)==0 &&
      timeline.addTrack(1,0)==1 && timeline.addRegion(1,0,0,0,4)==0,"place audio beside the MIDI track");
check(MediaTimelineBounce.mix(timeline,[0,1],map,result),"mix both tracks to PCM");
<<< "frames and two signal samples",result.frames(),result.sampleAt(0,0),result.sampleAt(4123,0) >>>;
