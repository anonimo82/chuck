// MXML-C15: export Score Dynamics To Midi.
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
ScoreNote note;
check(note.pitch(0,4,0,"") && measure.add(note,1,1,@(0,1),@(1,1),0)==0,"insert C4");
check(note.expression(0,"f"),"mark forte");
ScoreMidiPolicy policy;
MidiSequence sequence;
string diagnostics[0];
check(MusicScoreMidi.toMidi(score,sequence,480,[0],policy,diagnostics),"convert score to MIDI");
int data[5];
check(sequence.noteData(1,0,data),"inspect MIDI note");
<<< "forte MIDI velocity", data[4] >>>;
