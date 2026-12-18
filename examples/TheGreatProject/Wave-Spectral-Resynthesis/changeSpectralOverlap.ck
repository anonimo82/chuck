// AUD-55.03: change spectral overlap.
@import "../../../tools/multimedia/audio/AudioWaveSpectral.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

AudioBuffer buffer;
AudioWaveGenerator.tone(buffer,2048,8192,0,512,0.5);
AudioWaveSpectral.edit(buffer,256,2,2,[0.0,2048.0,0.0,4096.0,1.0]);
<<< "50 percent overlap", buffer.sampleAt(1540,0) >>>;
AudioWaveSpectral.edit(buffer,256,2,4,[0.0,2048.0,0.0,4096.0,1.0]);
<<< "75 percent overlap", buffer.sampleAt(1540,0) >>>;
