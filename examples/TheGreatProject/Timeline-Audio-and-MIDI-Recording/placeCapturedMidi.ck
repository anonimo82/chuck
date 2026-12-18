// ARD-16.02: place captured midi.
@import "../../../tools/multimedia/midi/MediaTimelineTakes.ck";

MediaTimelineSession session;
session.create((second/samp)$int,2,480,120.0);
session.addTrack(0,1);
MidiCapture take;
take.create(480,120.0);
take.append(0.0,0x90,60,90);
take.append(0.25,0x80,60,0);
MediaTimelineTakes.placeMidi(session,0,take,120,480,0);
<<< "notes in recorded sequence", session.sequences[0].notes(0) >>>;
