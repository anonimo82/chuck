// ARD-20.03: schedule timeline capture.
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
<<< "source start in samples", (start-origin)/samp, "timeline position", session.tracks[0].selected().at(0).start >>>;
