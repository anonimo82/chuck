// ARD-21.01: monitor dry input.
@import "../../../tools/multimedia/midi/MediaTimelineMonitor.ck";

Step dry,wet;
0.25 => dry.next;
0.5 => wet.next;
Gain sink => blackhole;
MediaTimelineMonitor monitor;
monitor.select(dry,wet,sink,0);
1::samp => now;
<<< "monitored dry sample", sink.last() >>>;
