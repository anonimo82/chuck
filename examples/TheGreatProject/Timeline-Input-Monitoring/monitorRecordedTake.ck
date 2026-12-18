// ARD-21.02: monitor recorded take.
@import "../../../tools/multimedia/midi/MediaTimelineMonitor.ck";

Step dry,wet;
0.25 => dry.next;
0.5 => wet.next;
Gain sink => blackhole;
MediaTimelineMonitor monitor;
AudioBuffer take;
take.importSamples((second/samp)$int,1,[0.25,0.5,0.75]);
spork ~ monitor.playback(take,0,3,0,sink);
1::samp => now;
<<< "monitored take sample", sink.last() >>>;
