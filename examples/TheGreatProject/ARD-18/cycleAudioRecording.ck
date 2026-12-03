// ARD-18.01: cycle audio recording.
@import "../../../tools/multimedia/midi/MediaTimelineTakes.ck";

MediaTimelineSession session;
session.create((second/samp)$int,2,480,120.0);
session.addTrack(1,0);
session.addTrack(1,0);
Step left,right;
0.25 => left.next;
0.5 => right.next;

MediaTimelineTakes.cycle(session,[0,1],[left $ UGen,right $ UGen],now,4,2,10);
<<< "takes captured", session.audio.size()/2 >>>;
