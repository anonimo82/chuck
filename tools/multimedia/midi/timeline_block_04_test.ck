@import "MidiFileIO";
@import "./MediaAutomationLane.ck";
@import "./MediaMixerScene.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

class SoftwarePort extends MediaMidiEndpoint {
    MidiMsg @ last;
    fun int receive(MidiMsg message) {
        message @=> last;
        return 1;
    }
}

MediaAutomationLane lane;
2.0 => lane.origin;
2.0 => lane.rate;
check(lane.write(2.0, 0.0, "linear") && lane.write(3.0, 1.0, "step"), "write and time mapping");
check(Math.fabs(lane.read(2.5) - 0.5) < 0.00001, "continuous interpolation");
check(lane.write(2.0, 0.25, "step") && lane.curve.count() == 2 &&
      lane.read(2.5) == 0.25 && lane.read(3.0) == 1.0, "update and discrete interpolation");
MediaTimelineMixer mixer;
mixer.add(0);
mixer.add(1);
mixer.connect(0, 0, 1, 0, 1, 1.0);
mixer.at(0) @=> MediaMixerStrip strip;
mixer.routes[0] @=> MediaMixerRoute route;
check(lane.apply(2.5, strip, 0) && lane.apply(2.5, strip, 1) &&
      lane.apply(3.0, strip, 2) && lane.apply(2.5, route), "mixer targets");
check(strip.gain == 0.25 && strip.position == 0.25 && strip.muted &&
      route.send.gain() == 0.25, "applied mixer values");
MediaMixerScene scene;
check(scene.capture(mixer), "store scene");
1.0 => strip.gain => route.send.gain;
0 => strip.muted;
check(scene.recall(mixer) && strip.gain == 0.25 && strip.muted &&
      route.send.gain() == 0.25, "recall scene");
mixer.disconnect(0);
check(!scene.recall(mixer), "reject changed scene topology");

SoftwarePort endpoint;
lane.write(2.0, 64.0, "step");
check(lane.emit(2.0, endpoint, 0xb2, 7) && endpoint.last.data1 == 0xb2 &&
      endpoint.last.data2 == 7 && endpoint.last.data3 == 64, "CC automation");
check(lane.emit(2.0, endpoint, 0xd2, 0) && endpoint.last.data2 == 64 &&
      endpoint.last.data3 == 0, "channel pressure automation");
check(lane.emit(2.0, endpoint, 0xa2, 60) && endpoint.last.data2 == 60 &&
      endpoint.last.data3 == 64, "poly pressure automation");
check(lane.emit(2.0, endpoint, 0xc2, 0) && endpoint.last.data2 == 64, "program automation");
lane.write(2.0, 8193.0, "step");
check(lane.emit(2.0, endpoint, 0xe2, 0) && endpoint.last.data2 == 1 &&
      endpoint.last.data3 == 64, "bend automation");

MidiSequence seq;
check(seq.create(480, 120.0) && seq.addNote(0, 13, 8, 0, 60, 90) &&
      seq.addNote(0, 36, 8, 0, 62, 80), "note fixture");
check(seq.setNote(0, 0, 14, 8, 61, 91, 2) && seq.tickAt(0, 1) == 14 &&
      seq.byteAt(0, 1, 0) == 0x92 && seq.byteAt(0, 2, 0) == 0x82 &&
      seq.byteAt(0, 1, 1) == 61 && seq.byteAt(0, 1, 2) == 91 &&
      seq.noteLength(0, 0) == 8, "edit paired note fields");
check(seq.quantize(0, 10, 0.5, 2, 0.3) && seq.tickAt(0, 1) == 13 &&
      seq.tickAt(0, 3) == 36 && seq.noteLength(0, 0) == 8, "swing threshold and strength");
check(seq.transposeNotes(0, [0], 12) && seq.byteAt(0, 1, 1) == 73 &&
      seq.byteAt(0, 3, 1) == 62 && !seq.transposeNotes(0, [0, 1], 60) &&
      seq.byteAt(0, 3, 1) == 62, "selective transposition and rollback");
check(seq.articulateNote(0, 0, 1, 0) && seq.noteLength(0, 0) == 23 &&
      seq.articulateNote(0, 0, 1, 2) && seq.noteLength(0, 0) == 25, "legato and overlap");
check(seq.splitNote(0, 0, 18) && seq.notes(0) == 3 && seq.noteLength(0, 0) == 5 &&
      seq.joinNotes(0, 0, 1) && seq.notes(0) == 2 && seq.noteLength(0, 0) == 25, "split and join");
check(!seq.setNote(0, 1, 37, 8, 73, 80, 2) && seq.notes(0) == 2, "ambiguous pairing rejected");
check(seq.addEvent(0, 50, [0xe2, 0, 64]) && seq.events(0) == 6 &&
      seq.duplicateEvent(0, 5, 10) && seq.tickAt(0, 1) == 10, "create duplicate and order events");
check(seq.setEvent(0, 1, 11, [0xd2, 20]) && seq.sizeAt(0, 1) == 2 &&
      seq.byteAt(0, 1, 1) == 20 && seq.removeEvent(0, 1) &&
      seq.events(0) == 6 && !seq.removeEvent(0, 1), "edit and remove channel events");
check(seq.addEvent(0, 60, [0xff, 1, 1, 65]) &&
      seq.addEvent(0, 61, [0xf0, 0x7d, 0xf7]) &&
      !seq.addEvent(0, 62, [0xff, 1, 2, 65]) &&
      !seq.addEvent(0, 62, [0xff, 0x2f, 0]) &&
      seq.events(0) == 8, "meta and SysEx events with structural validation");
