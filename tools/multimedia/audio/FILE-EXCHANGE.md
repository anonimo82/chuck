# Audio file exchange

`AudioBuffer.load` and `save` support WAV, AIFF, AU, FLAC, MP3, Ogg Vorbis and Opus with the corresponding libsndfile codecs available. `savePcm` selects PCM depth and optional seeded dither for supported lossless containers.

`AudioBuffer.saveTaggedWav(path, title, artist, album, date, genre, comment, cueFrames)` writes a new PCM WAV. Empty strings omit those tags. Cue positions are zero-based sample-frame indices, in strictly increasing order, with up to 100 cues. `AudioIO.fileTag(path, key)` reads tags in the same order using indices `0–5`. `AudioIO.readCueFrames(path, frames)` returns the cue count. Pass an empty array to query the count or an exactly sized array to fill it.

`VideoIO.transcodeAudioFile(source, destination, track, kbps)` encodes the selected audio track as AAC/ADTS (`.aac`), AAC/MP4 (`.m4a`) or WMA v2/ASF (`.wma`). It accepts mono or stereo input, uses a 48 kHz sample rate and supports a target bitrate of 32–256 kb/s. `VideoAudio.load(path, track)` also accepts standalone audio input. `VideoIO.convertAudio(source, destination, track)` can decode standalone audio to WAV.

`AudioWaveFileExport.writeBatch(source, starts, counts, paths)` applies the configured export settings to independent ranges in array order. It returns the number of completed outputs and retains those files if a later output fails. All writers create their destination exclusively.
