// ARD-19.01: comp audio takes.
@import "../../../tools/multimedia/midi/MediaTimelineTakes.ck";

MediaTimelineSession session;
session.create((second/samp)$int,2,480,120.0);
session.addTrack(1,0);
session.addTrack(1,0);
Step left,right;
0.25 => left.next;
0.5 => right.next;

MediaTimelineTakes.cycle(session,[0,1],[left $ UGen,right $ UGen],now,4,2,10);
MediaTimelineTakes.comp(session.tracks[0],[1,0,0,2,0,2,0,2,2,2]) => int composite;
session.tracks[0].select(composite);
<<< "comp regions", session.tracks[0].selected().regions.size() >>>;
