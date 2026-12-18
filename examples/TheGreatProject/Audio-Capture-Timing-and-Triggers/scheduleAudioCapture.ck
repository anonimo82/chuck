// AUD-57.01: schedule audio capture.
@import "../../../tools/multimedia/audio/AudioWaveRecording.ck";

AudioBuffer buffer;
Step left, right, aux;
0.25 => left.next;
0.5 => right.next;
0.75 => aux.next;

now + 10::samp => time start;
AudioWaveRecording.capture([left $ UGen],start,8,0.0,0,buffer);
<<< "samples elapsed since scheduled start", (now-start)/samp >>>;
