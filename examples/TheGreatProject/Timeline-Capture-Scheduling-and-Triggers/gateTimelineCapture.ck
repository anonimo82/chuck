// ARD-20.01: gate timeline capture.
@import "../../../tools/multimedia/midi/MediaTimelineTakes.ck";

MediaTimelineSession session;
session.create((second/samp)$int,2,480,120.0);
session.addTrack(1,0);
session.addTrack(1,0);
Step left,right;
0.25 => left.next;
0.5 => right.next;

fun void openGate() { 2::samp => now; 0.8 => left.next; }
spork ~ openGate();
MediaTimelineTakes.punch(session,[0,1],[left $ UGen,right $ UGen],now,now+10::samp,0,0.7,3,null,0);
<<< "captured sample", session.audio[0].sampleAt(0,0) >>>;
