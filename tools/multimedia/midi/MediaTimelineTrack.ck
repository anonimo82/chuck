@import "./MediaTimelinePlaylist.ck";

public class MediaTimelineTrack {
    int channels;
    int midi;
    int active;
    MediaTimelinePlaylist @ playlists[0];

    fun MediaTimelinePlaylist selected() {
        if(active<0 || active>=playlists.size()) return null;
        return playlists[active];
    }

    fun int clonePlaylist() {
        if(selected()==null || playlists.size()>=256) return -1;
        selected().duplicate() @=> MediaTimelinePlaylist copy;
        if(copy==null) return -1;
        playlists << copy;
        return playlists.size()-1;
    }

    fun int select(int index) {
        if(index<0 || index>=playlists.size()) return 0;
        index=>active;
        return 1;
    }

    fun MediaTimelineTrack duplicate() {
        MediaTimelineTrack copy;
        channels=>copy.channels;
        midi=>copy.midi;
        for(auto playlist : playlists) {
            if(playlist==null) return null;
            playlist.duplicate() @=> MediaTimelinePlaylist current;
            if(current==null) return null;
            copy.playlists << current;
        }
        if(!copy.select(active)) return null;
        return copy;
    }
}
