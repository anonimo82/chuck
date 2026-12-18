// AUD-58.04: solo audio channel.
@import "../../../tools/multimedia/audio/AudioWavePlayback.ck";

AudioBuffer buffer;
buffer.importSamples((second/samp)$int,2,[0.25,0.75,0.25,0.75,0.25,0.75]);
Gain sink => blackhole;
spork ~ AudioWavePlayback.play(buffer,0,3,1.0,1,1,[sink $ UGen]);
1::samp => now;
<<< "right channel only", sink.last() >>>;
