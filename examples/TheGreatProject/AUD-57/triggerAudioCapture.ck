// AUD-57.02: trigger audio capture.
@import "../../../tools/multimedia/audio/AudioWaveRecording.ck";

AudioBuffer buffer;
Step left, right, aux;
0.25 => left.next;
0.5 => right.next;
0.75 => aux.next;

fun void raiseInput() { 2::samp => now; 0.8 => left.next; }
0.1 => left.next;
spork ~ raiseInput();
AudioWaveRecording.capture([left $ UGen],now,8,0.5,10,buffer);
<<< "first sample after threshold", buffer.sampleAt(0,0) >>>;
