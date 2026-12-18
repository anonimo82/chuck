// AUD-57.03: set capture duration.
@import "../../../tools/multimedia/audio/AudioWaveRecording.ck";

AudioBuffer buffer;
Step left, right, aux;
0.25 => left.next;
0.5 => right.next;
0.75 => aux.next;

AudioWaveRecording.capture([left $ UGen],now,12,0.0,0,buffer);
<<< "frames captured", buffer.frames() >>>;
