@import "./MediaTimelineSession.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

MediaTimelineSession session;
check(session.create(8000,2,480,120.0) && !session.create(0,2,480,120.0) &&
      session.rate==8000 && session.outputChannels==2 && session.division==480,
      "session configuration");
AudioBuffer audio;
MidiSequence midi;
check(audio.create(10,8000,4) && midi.create(480,120.0) &&
      midi.addNote(0,0,240,0,60,90) && session.addAudio(audio)==0 &&
      session.addMidi(midi)==0,"independent audio and MIDI source");
check(session.addTrack(4,0)==0 && session.addTrack(0,1)==1 &&
      session.addTrack(1,0)==2 && session.addTrack(2,0)==3 &&
      session.addRegion(0,0,0,6,10)==0 && session.addRegion(1,0,0,100,240)==0 &&
      session.addRegion(2,0,0,0,10)== -1,"mixed tracks and linked regions");
session.tracks[0].selected() @=> MediaTimelinePlaylist playlist;
check(playlist.split(0,4) && playlist.at(1).offset==4 &&
      playlist.at(1).start==10 && playlist.join(0) && playlist.at(0).length==10 &&
      playlist.trim(0,3,5) && playlist.at(0).start==9,"split join and trim");
check(session.tracks[0].clonePlaylist()==1 && session.tracks[0].select(1) &&
      session.tracks[0].selected().remove(0) && session.tracks[0].select(0) &&
      session.tracks[0].selected().at(0).length==5,"alternative playlists");
session.duplicate() @=> MediaTimelineSession snapshot;
check(snapshot!=null && session.audio[0].setSample(0,0,0.5) &&
      session.sequences[0].addNote(0,480,240,0,65,91) &&
      snapshot.audio[0].sampleAt(0,0)==0.0 && snapshot.sequences[0].notes(0)==1 &&
      session.restore(snapshot) && session.sequences[0].notes(0)==1 &&
      session.audio[0].sampleAt(0,0)==0.0,"duplicate and restore independent snapshot");
session.tracks[0].selected() @=> playlist;
check(playlist.insert(0,0,0,0,2) && playlist.at(0).length==2 &&
      playlist.concatenate([1,0],20) && playlist.at(1).start==20 &&
      playlist.at(0).start==25 && !playlist.concatenate([1,1],0),"insert and concatenate regions");
check(session.sequences[0].save("session-source.mid") &&
      session.audio[0].saveBackup("session-source.wav"),"export source assets");
