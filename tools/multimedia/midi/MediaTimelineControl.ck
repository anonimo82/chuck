@import "./MediaTimelineSession.ck";

public class MediaTimelineControl {
    MediaTimelineSession @ session;
    Event changed;
    int revision;

    fun int bind(MediaTimelineSession target) {
        if(target==null || target.rate<1 || target.division<1) return 0;
        target @=> session;
        0=>revision;
        return 1;
    }

    // Operation arrays: add track, add region, move, remove, select playlist.
    fun int edit(MediaTimelineSession target, int op[]) {
        if(op==null || op.size()<2 || op.size()>6) return 0;
        if(op[0]==0 && op.size()==3) return target.addTrack(op[1],op[2])>=0;
        if(op[0]==1 && op.size()==6) return target.addRegion(op[1],op[2],op[3],op[4],op[5])>=0;
        if(op[1]<0 || op[1]>=target.tracks.size() || op.size()<3) return 0;
        target.tracks[op[1]] @=> MediaTimelineTrack track;
        if(track==null || track.selected()==null) return 0;
        if(op[0]==4 && op.size()==3) return track.select(op[2]);
        if(op[0]==3 && op.size()==3) return track.selected().remove(op[2]);
        if(op[0]!=2 || op.size()!=4) return 0;
        track.selected().at(op[2]) @=> MediaTimelineRegion region;
        return region!=null && region.set(region.source,region.offset,op[3],region.length);
    }

    // Publish the edited track layout once the entire batch has succeeded.
    fun int apply(int operations[][]) {
        if(session==null || operations==null || operations.size()<1 || operations.size()>256) return 0;
        MediaTimelineSession staged;
        if(!staged.create(session.rate,session.outputChannels,session.division,session.tempo)) return 0;
        session.audio @=> staged.audio;
        session.sequences @=> staged.sequences;
        for(auto track : session.tracks) {
            if(track==null) return 0;
            track.duplicate() @=> MediaTimelineTrack copy;
            if(copy==null) return 0;
            staged.tracks << copy;
        }
        for(auto op : operations) if(!edit(staged,op)) return 0;
        staged.tracks @=> session.tracks;
        revision++;
        changed.broadcast();
        return 1;
    }

    fun int schedule(time when, int operations[][]) {
        if(session==null || when<now || operations==null || operations.size()<1 ||
           operations.size()>256) return 0;
        session @=> MediaTimelineSession bound;
        int snapshot[0][0];
        for(auto op : operations) {
            if(op==null || op.size()<2 || op.size()>6) return 0;
            int row[0];
            for(auto value : op) row << value;
            snapshot << row;
        }
        when=>now;
        if(bound!=session) return 0;
        return apply(snapshot);
    }

    // Decode an OSC message supplied by the caller's receiver.
    fun int receive(OscMsg message) {
        if(message==null) return 0;
        -1=>int opcode;
        if(message.address=="/timeline/track/add" && message.typetag=="ii") 0=>opcode;
        else if(message.address=="/timeline/region/add" && message.typetag=="iiiii") 1=>opcode;
        else if(message.address=="/timeline/region/move" && message.typetag=="iii") 2=>opcode;
        else if(message.address=="/timeline/region/remove" && message.typetag=="ii") 3=>opcode;
        else if(message.address=="/timeline/playlist/select" && message.typetag=="ii") 4=>opcode;
        if(opcode<0 || message.numArgs()!=message.typetag.length()) return 0;
        int op[0];
        op << opcode;
        for(0=>int i; i<message.numArgs(); i++) op << message.getInt(i);
        return apply([op]);
    }

    // Drain queued messages after waiting on the supplied OscIn event.
    fun int poll(OscIn input, int limit) {
        if(input==null || limit<1 || limit>256) return 0;
        OscMsg message;
        0=>int accepted;
        repeat(limit) {
            if(!input.recv(message)) break;
            receive(message) +=> accepted;
        }
        return accepted;
    }
}
