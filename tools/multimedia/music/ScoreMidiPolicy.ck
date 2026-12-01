@import "./ScoreNote.ck";

public class ScoreMidiPolicy {
    fun int velocity(ScoreNote note) {
        if(note.velocity>=1 && note.velocity<=127) return note.velocity;
        if(!note.dynamics.size()) return 80;
        return level(note.dynamics[note.dynamics.size()-1]);
    }

    fun int velocityAt(ScoreNote note, string context) {
        if(note.velocity<1 && !note.dynamics.size() && context.length()) return level(context);
        return velocity(note);
    }

    fun int level(string dynamic) {
        if(dynamic=="pp") return 40;
        if(dynamic=="p") return 54;
        if(dynamic=="mp") return 68;
        if(dynamic=="f") return 100;
        if(dynamic=="ff") return 116;
        return 80;
    }

    fun int gate(ScoreNote note, int ticks) {
        for(auto symbol : note.articulations)
            if(symbol=="staccato") return Math.max(1,ticks/2) $ int;
        return ticks;
    }

    // Trill alternation count. Override to implement another convention.
    fun int strokes(ScoreNote note, int ticks, int ppq) {
        for(auto symbol : note.ornaments)
            if(symbol=="trill-mark" || symbol=="trill")
                return Math.max(1,Math.min(16,ticks/Math.max(1,ppq/8))) $ int;
        return 1;
    }
}
