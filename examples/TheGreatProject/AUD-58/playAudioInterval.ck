// AUD-58.01: play audio interval.
@import "../../../tools/multimedia/audio/AudioWavePlayback.ck";

AudioBuffer buffer;
buffer.importSamples((second/samp)$int,1,[0.2,0.4,0.6,0.8]);
Gain sink => blackhole;
<<< "played selected frames", AudioWavePlayback.play(buffer,1,2,1.0,1,-1,[sink $ UGen]) >>>;
