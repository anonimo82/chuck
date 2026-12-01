@import "./ScorePart.ck";

public class MusicScore {
    120.0=>float initialBpm;
    ScorePart @ parts[0];
    string groupNames[0];
    int groupFirst[0];
    int groupLast[0];

    fun int tempo(float bpm) {
        if(!(bpm>=1 && bpm<=1000)) return 0;
        bpm=>initialBpm;
        return 1;
    }

    fun ScorePart part(string id, string label, int staves) {
        if(parts.size()>=256 || id==null) return null;
        for(auto item : parts) if(item.id==id) return null;
        ScorePart added;
        if(!added.setup(id,label,staves)) return null;
        parts << added;
        return added;
    }

    // Part-group ranges are half-open. Nested groups are allowed.
    fun int group(string label, int first, int end) {
        if(label==null || label.length()>128 || first<0 || first>=end ||
           end>parts.size() || groupNames.size()>=256) return 0;
        for(0=>int i; i<groupNames.size(); i++) {
            if(groupFirst[i]==first && groupLast[i]==end && groupNames[i]==label) return 0;
            if(groupFirst[i]<first && first<groupLast[i] && groupLast[i]<end) return 0;
            if(first<groupFirst[i] && groupFirst[i]<end && end<groupLast[i]) return 0;
        }
        groupNames << label;
        groupFirst << first;
        groupLast << end;
        return 1;
    }

    fun float secondsAt(int partIndex, int bar, vec2 onset) {
        if(partIndex<0 || partIndex>=parts.size()) return -1.0;
        return parts[partIndex].secondsAt(bar,onset,initialBpm);
    }
}
