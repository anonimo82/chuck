@import "./MediaMidiScale.ck";
@import "./MediaTimeAnchor.ck";
@import "./MediaMetronome.ck";
@import "./MediaTimelineSession.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun int near(float a, float b) { return Math.fabs(a-b)<0.00001; }

MidiSequence seq;
check(seq.create(480,120.0) && seq.addChord(0,0,120,0,[60,64,67],90), "existing chord");
MediaMidiScale scale;
check(scale.configure(0,0xab5) && scale.includes(64) && !scale.includes(61) &&
      scale.nearest(61)==60, "scale membership and nearest pitch");
check(scale.addChord(seq,0,240,120,1,62,80,[0,2,4]) &&
      seq.notes(0)==6, "scale degree harmony");
int note[5];
check(seq.noteData(0,4,note) && note[0]==240 && note[2]==1 && note[3]==65,
      "read generated note fields");
check(seq.setNotes(0,[0,12,100,0,61,72,1,12,110,0,65,80]) &&
      seq.noteData(0,1,note) && note[0]==12 && note[1]==100 && note[3]==61 && note[4]==72,
      "transform group position duration pitch and velocity");
check(!seq.setNotes(0,[1,24,80,0,61,90,2,12,110,0,128,80]) &&
      seq.noteData(0,1,note) && note[0]==12, "invalid subsequent row rolls back group");
check(near(MediaMidiScale.frequency(6900,432),432) &&
      near(MediaMidiScale.centsAt(MediaMidiScale.frequency(6950,432),432),6950) &&
      MediaMidiScale.frequency(6950,432)>432, "reference tuning and microtonal conversion");

check(seq.addCC(0,361,1,0,12) && seq.addCC(0,361,1,32,34) &&
      seq.addProgram(0,362,1,40), "bank and program");
MediaTimelineSession session;
check(session.create(48000,2,480,120.0) && session.addMidi(seq)==0 &&
      session.addTrack(0,1)==0 && session.addRegion(0,0,0,0,360)==0, "source region");
check(session.duplicateMidiRegion(0,0,400,0,-1)==1 &&
      session.tracks[0].selected().at(1).source==0, "linked region");
check(session.duplicateMidiRegion(0,0,800,1,-1)==2 &&
      session.tracks[0].selected().at(2).source==1 && session.sequences[1].notes(0)==6,
      "independent region");
check(session.duplicateMidiRegion(0,0,1200,1,1)==3 &&
      session.sequences[2].notes(0)==3 && session.sequences[2].noteData(0,0,note) &&
      note[2]==1 && session.sequences[0].notes(0)==6, "isolated MIDI channel");
MidiSequence tail, filtered;
check(tail.create(480,120.0) && tail.addNote(0,0,120,0,60,90) &&
      tail.addNote(0,300,120,1,65,90) && filtered.copyChannelFrom(tail,0) &&
      filtered.notes(0)==1 && session.midiLength(filtered)==420, "filtered channel retains trailing range");
check(session.sequences[1].removeNote(0,0) && session.sequences[0].notes(0)==6,
      "independent source edit");
check(!session.sequences[2].copyChannelFrom(null,1) && session.sequences[2].notes(0)==3,
      "null source preserves channel copy");

check(seq.addTempo(480,60.0) && seq.addTempoRamp(960,1920,60.0,120.0,2) &&
      !seq.addTempoRamp(1440,2400,90.0,180.0,2), "tempo ramp and conflict rollback");
check(seq.addEvent(0,0,[0xff,0x58,4,4,2,24,8]) &&
      seq.addEvent(0,1920,[0xff,0x58,4,3,3,24,8]), "time signature changes");
MediaMusicalTime map;
check(map.load(seq) && near(map.secondsAt(480),0.5) &&
      near(map.secondsAt(960),1.5) && near(map.secondsAt(1440),2.5) &&
      near(map.secondsAt(1920),3.166666), "tempo integration");
check(near(map.tickAtSeconds(map.secondsAt(1700)),1700) &&
      near(map.tickAtBeat(map.beatAt(1700)),1700), "seconds and beat round trip");
check(near(map.unitsAt(960,48000),72000) && near(map.tickAtUnits(36,24),960),
      "audio samples and video frames");
map.barAt(2280)=>vec2 position;
check(position.x==1 && near(position.y,1.5) && near(map.tickAtBar(1,1.5),2280),
      "bar and fractional beat in changed meter");
check(near(map.tickAtBar(2,0),2640), "bar length after meter change");

MediaTimeAnchor absolute, musical;
check(absolute.set(1.5,0) && musical.set(960,1) &&
      near(absolute.tickAt(map),960) && near(musical.secondsAt(map),1.5), "both anchors");
MidiSequence faster;
check(faster.create(480,120.0) && map.load(faster) &&
      near(absolute.secondsAt(map),1.5) && near(absolute.tickAt(map),1440) &&
      near(musical.secondsAt(map),1.0) && near(musical.tickAt(map),960), "anchors across tempo edits");

check(map.load(seq), "reload musical map");
MediaMetronome click;
check(click.configure(2,0.9,0.6,0.3) && !click.configure(0,1.0,1.0,1.0), "metronome config");
click.clicks(map,1,1) @=> vec2 schedule[];
check(schedule.size()==6 && near(schedule[0].x,map.secondsAt(1920)) &&
      near(schedule[1].x,map.secondsAt(2040)) && near(schedule[0].y,0.9) &&
      near(schedule[1].y,0.3) && near(schedule[2].y,0.6), "accent and subdivision schedule");
Step silence=>Gain target=>blackhole;
now=>time before;
check(click.play(map,1,1,target) && near((now-before-samp)/second,schedule[5].x-schedule[0].x),
      "native click playback and timing");
