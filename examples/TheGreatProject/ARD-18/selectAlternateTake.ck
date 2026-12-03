// ARD-18.02: select alternate take.
@import "../../../tools/multimedia/midi/MediaTimelineTakes.ck";

MediaTimelineSession session;
session.create((second/samp)$int,2,480,120.0);
session.addTrack(1,0);
session.addTrack(1,0);
Step left,right;
0.25 => left.next;
0.5 => right.next;

MediaTimelineTakes.cycle(session,[0,1],[left $ UGen,right $ UGen],now,4,2,10);
session.tracks[0].select(1);
<<< "selected playlist", session.tracks[0].active >>>;
