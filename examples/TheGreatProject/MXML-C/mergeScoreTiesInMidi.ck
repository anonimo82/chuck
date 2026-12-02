// MXML-C14: merge Score Ties In Midi.
@import "../../../tools/multimedia/music/MusicScoreMidi.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MusicScore score;
score.part("P1","Piano",1) @=> ScorePart part;
part.measure("1") @=> ScoreMeasure measure;
part.measure("2") @=> ScoreMeasure next;
ScoreNote head, tail;
check(head.pitch(0,4,0,"") && tail.pitch(0,4,0,"") &&
      measure.add(head,1,1,@(3,1),@(1,1),0)==0 &&
      next.add(tail,1,1,@(0,1),@(1,1),0)==0 &&
      part.link(0,1,0,0,1,0),"tie adjacent pitches");

ScoreMidiPolicy policy;
MidiSequence sequence;
string diagnostics[0];
check(MusicScoreMidi.toMidi(score,sequence,480,[0,1],policy,diagnostics),"convert score to MIDI");
<<< "notes and merged length", sequence.notes(1), sequence.noteLength(1,0) >>>;
