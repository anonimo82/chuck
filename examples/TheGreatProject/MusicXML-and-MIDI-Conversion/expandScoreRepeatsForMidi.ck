// MXML-C18: expand Score Repeats For Midi.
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
check(measure.repeats(1,0) && measure.repeats(0,2),"mark repeat");
MusicScoreMidi.itinerary(part) @=> int order[];
ScoreMidiPolicy policy;
MidiSequence sequence;
string diagnostics[0];
check(MusicScoreMidi.toMidi(score,sequence,480,order,policy,diagnostics),"convert score to MIDI");
<<< "written measures and itinerary length", part.measures.size(), order.size() >>>;
