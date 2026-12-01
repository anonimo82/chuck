@import "./ScoreTime.ck";

public class ScoreNote {
    vec2 onset;
    vec2 length;
    int staff;
    int voice;
    int rest;
    int pitched;
    -1=>int velocity;
    int step;
    int octave;
    float alter;
    string accidental;
    int chord;
    int noteType;
    int dots;
    int actualNotes;
    int normalNotes;
    string dynamics[0];
    string articulations[0];
    string ornaments[0];
    string lyrics[0];
    int verses[0];
    string syllabics[0];

    // Natural staff steps run C, D, E, F, G, A, B.
    fun int pitch(int letter, int register, float semitones, string printedAccidental) {
        if(letter<0 || letter>6 || register< -1 || register>9 ||
           !(semitones>= -8 && semitones<=8) || printedAccidental==null) return 0;
        letter=>step;
        register=>octave;
        semitones=>alter;
        printedAccidental=>accidental;
        0=>rest;
        1=>pitched;
        return 1;
    }

    fun float soundingPitch(int chromatic, int octaves) {
        if(rest || chromatic< -127 || chromatic>127 || octaves< -8 || octaves>8) return -1.0;
        [0,2,4,5,7,9,11] @=> int natural[];
        return 12*(octave+1+octaves)+natural[step]+alter+chromatic;
    }

    // noteType is the denominator of a whole note (1 whole, 4 quarter).
    fun int rhythm(int type, int marks, int actual, int normal) {
        if(type<1 || type>1024 || (type&(type-1)) || marks<0 || marks>4 ||
           actual<1 || actual>64 || normal<1 || normal>64) return 0;
        type=>noteType;
        marks=>dots;
        actual=>actualNotes;
        normal=>normalNotes;
        return 1;
    }

    fun vec2 notatedLength() {
        if(noteType<1 || noteType>1024 || dots<0 || dots>4 ||
           actualNotes<1 || actualNotes>64 || normalNotes<1 || normalNotes>64) return @(-1,1);
        1<<dots=>int factor;
        return ScoreTime.fraction(4*(2*factor-1)*normalNotes,noteType*factor*actualNotes);
    }

    fun int expression(int kind, string symbol) {
        if(symbol==null || !symbol.length() || symbol.length()>128 || kind<0 || kind>2) return 0;
        if(kind==0 && dynamics.size()<32) dynamics << symbol;
        else if(kind==1 && articulations.size()<32) articulations << symbol;
        else if(kind==2 && ornaments.size()<32) ornaments << symbol;
        else return 0;
        return 1;
    }

    fun int lyric(int verse, string syllable, string syllabic) {
        if(verse<1 || verse>128 || syllable==null || !syllable.length() || syllable.length()>4096 ||
           syllabic==null || lyrics.size()>=128 ||
           (syllabic!="single" && syllabic!="begin" && syllabic!="middle" && syllabic!="end")) return 0;
        for(auto existing : verses) if(existing==verse) return 0;
        verses << verse;
        lyrics << syllable;
        syllabics << syllabic;
        return 1;
    }
}
