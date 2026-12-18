// ARD-17.01: punch in audio.
@import "../../../tools/multimedia/midi/MediaTimelineTakes.ck";

MediaTimelineSession session;
session.create((second/samp)$int,2,480,120.0);
session.addTrack(1,0);
session.addTrack(1,0);
Step left,right;
0.25 => left.next;
0.5 => right.next;

now => time origin;
origin+2::samp => time start;
origin+10::samp => time stop;
MediaTimelineTakes.punch(session,[0,1],[left $ UGen,right $ UGen],start,stop,5,0.0,0,null,0);
<<< "start offset in samples", (start-origin)/samp, "first captured sample", session.audio[0].sampleAt(0,0) >>>;
