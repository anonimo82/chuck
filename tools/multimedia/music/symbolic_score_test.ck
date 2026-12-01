@import "./MusicScore.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun int near(float a, float b) { return Math.fabs(a-b)<0.00001; }

MusicScore score;
check(score.tempo(120) && score.parts.size()==0, "score document");
score.part("P1","Piano",2) @=> ScorePart piano;
score.part("P2","Clarinet",1) @=> ScorePart wind;
score.part("P3","Voice",1) @=> ScorePart vocal;
check(piano!=null && wind!=null && vocal!=null && score.part("P1","Duplicate",2)==null &&
      piano.instrument(1,"Piano",0) && wind.instrument(1,"Clarinet",71) &&
      piano.staves==2 && wind.programs[0]==71, "parts staves and instruments");
check(score.group("Ensemble",0,3) && score.group("Duo",1,3) &&
      !score.group("Crosses",0,2), "nested part groups");
piano.measure("0") @=> ScoreMeasure pickup;
check(pickup!=null && pickup.number=="0" && pickup.meter(3,8,@(1,1)) &&
      pickup.beats==3 && pickup.beatUnit==8, "pickup and meter");
check(pickup.key(1,-2,"minor") && pickup.clef(1,"G",2,0) && pickup.clef(2,"F",4,0) &&
      pickup.transpose(1,-1,-2,0), "key clefs and transposition");
piano.measure("1") @=> ScoreMeasure fullBar;
check(fullBar!=null && fullBar.span==@(3,2) && fullBar.fifths[0]==-2 &&
      fullBar.clefs[1]=="F" && fullBar.chromatic[0]==-2, "measure attributes carry forward");

ScoreNote note, chord, bass, silent, tail;
check(note.pitch(0,4,0.5,"quarter-sharp") && note.accidental=="quarter-sharp" &&
      near(note.soundingPitch(pickup.chromatic[0],0),58.5), "spelled microtonal pitch and sounding transposition");
check(note.rhythm(8,1,3,2) && note.notatedLength()==@(1,2) &&
      ScoreTime.add(@(1,3),@(1,6))==@(1,2) &&
      ScoreTime.add(@(1,1000000000),@(1,999999999)).x<0, "dots tuplets and bounded exact time");
check(pickup.add(note,1,1,@(1,2),@(1,2),0)==0 &&
      chord.pitch(2,4,0,"natural") && pickup.add(chord,1,1,@(1,2),@(1,2),0)==1 &&
      chord.chord && !note.chord, "shared onset chord");
check(bass.pitch(5,2,-1,"flat") && pickup.add(bass,2,1,@(0,1),@(1,1),0)==2 &&
      pickup.add(silent,1,2,@(0,1),@(1,1),1)==3 &&
      pickup.voiceNotes(1,2).size()==1 && silent.rest, "independent voice rest and simultaneous staff");
ScoreNote clash;
check(clash.pitch(3,4,0,"") && pickup.add(clash,1,1,@(3,4),@(1,4),0)==-1 &&
      !pickup.meter(2,4,@(3,4)), "overlap and span checks");
check(tail.pitch(0,4,0.5,"") && fullBar.add(tail,1,1,@(0,1),@(1,2),0)==0 &&
      piano.link(0,1,0,0,1,0) && !piano.link(0,1,0,1,1,0) &&
      piano.link(1,2,0,1,1,0) && piano.links.size()==2, "tie and separate numbered slur");
check(note.expression(0,"mf") && note.expression(1,"staccato") && note.expression(2,"trill") &&
      note.dynamics[0]=="mf" && note.articulations[0]=="staccato" && note.ornaments[0]=="trill",
      "dynamics articulations and ornaments");
check(note.lyric(1,"lu","begin") && note.lyric(2,"la","single") &&
      !note.lyric(1,"duplicate","end") && tail.lyric(1,"na","end"), "numbered lyric syllables");
check(pickup.direction(0,0,@(1,2),"",60) && pickup.direction(0,0,@(0,1),"",120) &&
      !pickup.direction(0,0,@(0,1),"",100) &&
      fullBar.direction(1,1,@(0,1),"rubato",0) &&
      near(score.secondsAt(0,1,@(1,2)),1.25), "tempo map and agogic marking");
check(pickup.direction(2,1,@(1,2),"Cmaj7",0) &&
      fullBar.direction(3,0,@(1,4),"dolce",0) &&
      fullBar.directions[1].text=="dolce", "harmony and general text directions");
check(pickup.repeats(1,0) && fullBar.repeats(0,2) &&
      fullBar.ending(1,[1,3]) && !fullBar.ending(1,[1,1]) &&
      fullBar.navigation("coda-A","segno-A") && fullBar.endingNumbers[1]==3 &&
      fullBar.coda=="coda-A" && fullBar.segno=="segno-A", "repeats alternate endings coda and segno");
check(fullBar.ending(2,[1,3]) && fullBar.endingNumbers.size()==2 &&
      fullBar.endingStopNumbers[1]==3 && fullBar.endingType==2,
      "alternate ending starts and stops in one measure");
