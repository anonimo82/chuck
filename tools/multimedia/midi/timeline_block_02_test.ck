@import "./MediaTimelineRender.ck";
@import "./MediaTimelineTakes.ck";
@import "./MediaTimelineMonitor.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

MediaTimelineSession session;
check(session.create((second/samp) $ int,2,480,120.0) &&
      session.addTrack(1,0)==0 && session.addTrack(1,0)==1 &&
      session.addTrack(0,1)==2,"initialize multitrack session");
Step left,right;
0.25=>left.next; 0.5=>right.next;
now=>time origin;
check(MediaTimelineTakes.punch(session,[0,1],[left $ UGen,right $ UGen],
       origin+2::samp,origin+10::samp,5,0.2,0,null,0) &&
      now==origin+10::samp && session.audio[0].frames()==8 &&
      session.audio[0].sampleAt(0,0)==0.25 && session.audio[1].sampleAt(0,0)==0.5,
      "scheduled punch on two audio tracks");
Event ready;
fun void trigger() { 2::samp=>now; ready.broadcast(); }
spork ~ trigger();
check(MediaTimelineTakes.punch(session,[0,1],[left $ UGen,right $ UGen],
       now,now+6::samp,5,0.2,0,ready,1) && session.audio[2].frames()==4 &&
      session.tracks[0].active==1,"event gated alternate take");
check(MediaTimelineTakes.cycle(session,[0,1],[left $ UGen,right $ UGen],now,4,2,10) &&
      session.tracks[0].playlists.size()==4 && session.tracks[0].active==3,
      "cycle recording creates alternate playlists");
check(MediaTimelineTakes.comp(session.tracks[0],[0,0,0,3,0,3,0,1,2,3])==4 &&
      session.tracks[0].select(4) && session.tracks[0].selected().at(1).offset==1,
      "comp from two takes");
session.tracks[0].selected() @=> MediaTimelinePlaylist playlist;
check(playlist.groupRegions([0,1],9) && playlist.at(0).group==9 &&
      playlist.moveGroup(9,2) && playlist.at(1).start==5 && playlist.moveGroup(9,-2) &&
      playlist.groupRegions([1],0) && playlist.at(1).group==0 &&
      playlist.rippleDelete(1,2) && playlist.at(0).length==1 &&
      playlist.at(1).start==1,"region grouping and ripple");

MidiCapture take;
check(take.create(480,120.0) && take.append(0.0,0x90,60,90) &&
      take.append(0.25,0x80,60,0) && MediaTimelineTakes.placeMidi(session,2,take,120,480,0) &&
      session.sequences[0].notes(0)==1 && session.tracks[2].selected().at(0).length==480,
      "MIDI capture publishes an in-memory take");

check(session.addRegion(0,0,0,0,3)==2 && session.addRegion(0,2,0,0,3)==3,
      "overlapping regions");
1=>playlist.at(3).priority;
1.0=>playlist.at(3).opacity;
2.0=>playlist.at(3).gain;
1=>playlist.at(3).fadeIn;
check(playlist.at(3).envelope.add(0.0,0.5,"linear"),"region envelope");
AudioBuffer rendered;
check(MediaTimelineRender.audioTrack(session,0,rendered) &&
      rendered.sampleAt(0,0)==0.0 && rendered.sampleAt(1,0)==0.25,
      "priority opacity gain envelope and fade");
check(MediaTimelineRender.transform(session,0,2,1,1.5,1.25) &&
      session.audio[0].frames()==8 && playlist.at(2).length==2,"non-destructive reverse tempo pitch");

Gain sink=>blackhole;
MediaTimelineMonitor monitor;
check(monitor.select(left,right,sink,0),"route dry input");
samp=>now;
check(sink.last()==0.25 && monitor.select(left,right,sink,1),"select processed input");
samp=>now;
check(sink.last()==0.5 && monitor.playback(rendered,0,1,0,sink),"monitor and recorded playback");
monitor.clear();
