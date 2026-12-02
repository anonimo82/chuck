// ARD-21.03: monitor processed input.
@import "../../../tools/multimedia/midi/MediaTimelineMonitor.ck";

Step dry,wet;
0.25 => dry.next;
0.5 => wet.next;
Gain sink => blackhole;
MediaTimelineMonitor monitor;
monitor.select(dry,wet,sink,1);
1::samp => now;
<<< "monitored processed sample", sink.last() >>>;
