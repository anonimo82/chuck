// ARD-20.02: trigger timeline capture.
@import "../../../tools/multimedia/midi/MediaTimelineTakes.ck";

MediaTimelineSession session;
session.create((second/samp)$int,2,480,120.0);
session.addTrack(1,0);
session.addTrack(1,0);
Step left,right;
0.25 => left.next;
0.5 => right.next;

Event ready;
fun void trigger() { 2::samp => now; ready.broadcast(); }
spork ~ trigger();
MediaTimelineTakes.punch(session,[0,1],[left $ UGen,right $ UGen],now,now+10::samp,0,0.0,0,ready,0);
<<< "frames after event", session.audio[0].frames() >>>;
