# The Great Project examples

Examples are grouped by canonical capability family. Each script demonstrates one capability and lists its ID in the first comment. The collection covers F08 MusicXML, F11 file exchange, F12 capture and F13 effect chains, plus a PDF text-outline example from F09.

Build the optional multimedia chugins using the [multimedia build guide](../../tools/multimedia/README.md). Run examples from the repository root with the installed chugin directory on the auto-load path. The Windows build uses the following path.

    chuck --silent --chugin-path-auto-load:build/multimedia-windows/install/chugins examples/TheGreatProject/GIM-32/maskRasterEffect.ck

Capture examples use synthetic inputs and can run without physical audio, video or MIDI devices. File examples list their arguments in the script header. Use an existing media file for each input argument and an unused path or prefix in an existing writable directory for each output argument. Separate arguments with colons and use relative paths on Windows.

    chuck --silent --chugin-path-auto-load:build/multimedia-windows/install/chugins examples/TheGreatProject/AUD-60/roundTripWav.ck:build/example.wav

Image file examples use the installed ImageMagick coders. The Windows build script reports the coder directory under ImageMagick coders. In a separate shell, set MAGICK_CODER_MODULE_PATH to that directory, set MAGICK_HOME to the MSYS2 UCRT64 directory, and include its bin directory on PATH.


## ARD-16

| Capability | Example |
| --- | --- |
| ARD-16.01 | [recordTimelineAudio.ck](ARD-16/recordTimelineAudio.ck) |
| ARD-16.02 | [placeCapturedMidi.ck](ARD-16/placeCapturedMidi.ck) |
| ARD-16.03 | [recordTimelineTracks.ck](ARD-16/recordTimelineTracks.ck) |

## ARD-17

| Capability | Example |
| --- | --- |
| ARD-17.01 | [punchInAudio.ck](ARD-17/punchInAudio.ck) |
| ARD-17.02 | [punchOutAudio.ck](ARD-17/punchOutAudio.ck) |

## ARD-18

| Capability | Example |
| --- | --- |
| ARD-18.01 | [cycleAudioRecording.ck](ARD-18/cycleAudioRecording.ck) |
| ARD-18.02 | [selectAlternateTake.ck](ARD-18/selectAlternateTake.ck) |

## ARD-19

| Capability | Example |
| --- | --- |
| ARD-19.01 | [compAudioTakes.ck](ARD-19/compAudioTakes.ck) |

## ARD-20

| Capability | Example |
| --- | --- |
| ARD-20.01 | [gateTimelineCapture.ck](ARD-20/gateTimelineCapture.ck) |
| ARD-20.02 | [triggerTimelineCapture.ck](ARD-20/triggerTimelineCapture.ck) |
| ARD-20.03 | [scheduleTimelineCapture.ck](ARD-20/scheduleTimelineCapture.ck) |

## ARD-21

| Capability | Example |
| --- | --- |
| ARD-21.01 | [monitorDryInput.ck](ARD-21/monitorDryInput.ck) |
| ARD-21.02 | [monitorRecordedTake.ck](ARD-21/monitorRecordedTake.ck) |
| ARD-21.03 | [monitorProcessedInput.ck](ARD-21/monitorProcessedInput.ck) |

## ARD-72

| Capability | Example |
| --- | --- |
| ARD-72.01 | [exportTimelineAudioFormat.ck](ARD-72/exportTimelineAudioFormat.ck) |
| ARD-72.03 | [normalizeTimelineAudioExport.ck](ARD-72/normalizeTimelineAudioExport.ck) |
| ARD-72.04 | [ditherTimelineAudioExport.ck](ARD-72/ditherTimelineAudioExport.ck) |

## ARD-73

| Capability | Example |
| --- | --- |
| ARD-73.01 | [exportTimelineTimeRange.ck](ARD-73/exportTimelineTimeRange.ck) |
| ARD-73.02 | [exportTimelineRegion.ck](ARD-73/exportTimelineRegion.ck) |

## ARD-74

| Capability | Example |
| --- | --- |
| ARD-74.01 | [importTimelineAudioAndMidi.ck](ARD-74/importTimelineAudioAndMidi.ck) |

## AUD-55

| Capability | Example |
| --- | --- |
| AUD-55.01 | [resynthesizeAudio.ck](AUD-55/resynthesizeAudio.ck) |
| AUD-55.03 | [changeSpectralOverlap.ck](AUD-55/changeSpectralOverlap.ck) |

## AUD-56

| Capability | Example |
| --- | --- |
| AUD-56.01 | [captureMono.ck](AUD-56/captureMono.ck) |
| AUD-56.02 | [captureStereo.ck](AUD-56/captureStereo.ck) |
| AUD-56.03 | [captureMultichannel.ck](AUD-56/captureMultichannel.ck) |
| AUD-56.04 | [selectCaptureSource.ck](AUD-56/selectCaptureSource.ck) |

## AUD-57

| Capability | Example |
| --- | --- |
| AUD-57.01 | [scheduleAudioCapture.ck](AUD-57/scheduleAudioCapture.ck) |
| AUD-57.02 | [triggerAudioCapture.ck](AUD-57/triggerAudioCapture.ck) |
| AUD-57.03 | [setCaptureDuration.ck](AUD-57/setCaptureDuration.ck) |

## AUD-58

| Capability | Example |
| --- | --- |
| AUD-58.01 | [playAudioInterval.ck](AUD-58/playAudioInterval.ck) |
| AUD-58.04 | [soloAudioChannel.ck](AUD-58/soloAudioChannel.ck) |

## AUD-59

| Capability | Example |
| --- | --- |
| AUD-59.01 | [measureAudioLatency.ck](AUD-59/measureAudioLatency.ck) |
| AUD-59.02 | [overdubAudioBuffer.ck](AUD-59/overdubAudioBuffer.ck) |
| AUD-59.03 | [alignAudioOverdub.ck](AUD-59/alignAudioOverdub.ck) |

## AUD-60

| Capability | Example |
| --- | --- |
| AUD-60.01 | [roundTripWav.ck](AUD-60/roundTripWav.ck) |
| AUD-60.02 | [roundTripAiff.ck](AUD-60/roundTripAiff.ck) |
| AUD-60.03 | [roundTripAu.ck](AUD-60/roundTripAu.ck) |

## AUD-61

| Capability | Example |
| --- | --- |
| AUD-61.01 | [roundTripFlac.ck](AUD-61/roundTripFlac.ck) |
| AUD-61.02 | [roundTripMp3.ck](AUD-61/roundTripMp3.ck) |
| AUD-61.03 | [roundTripVorbis.ck](AUD-61/roundTripVorbis.ck) |
| AUD-61.04 | [roundTripOpus.ck](AUD-61/roundTripOpus.ck) |
| AUD-61.05 | [transcodeAdtsAac.ck](AUD-61/transcodeAdtsAac.ck) |
| AUD-61.06 | [transcodeM4a.ck](AUD-61/transcodeM4a.ck) |
| AUD-61.07 | [transcodeWma.ck](AUD-61/transcodeWma.ck) |

## AUD-62

| Capability | Example |
| --- | --- |
| AUD-62.01 | [tagWavTitle.ck](AUD-62/tagWavTitle.ck) |
| AUD-62.02 | [tagWavArtist.ck](AUD-62/tagWavArtist.ck) |
| AUD-62.03 | [tagWavAlbum.ck](AUD-62/tagWavAlbum.ck) |
| AUD-62.04 | [tagWavDate.ck](AUD-62/tagWavDate.ck) |
| AUD-62.05 | [tagWavGenre.ck](AUD-62/tagWavGenre.ck) |
| AUD-62.06 | [tagWavComment.ck](AUD-62/tagWavComment.ck) |
| AUD-62.07 | [writeWavCueFrames.ck](AUD-62/writeWavCueFrames.ck) |

## AUD-63

| Capability | Example |
| --- | --- |
| AUD-63.01 | [export24BitPcm.ck](AUD-63/export24BitPcm.ck) |
| AUD-63.03 | [ditherPcmExport.ck](AUD-63/ditherPcmExport.ck) |
| AUD-63.04 | [exportAudioRanges.ck](AUD-63/exportAudioRanges.ck) |
| AUD-63.05 | [exportAudioSelection.ck](AUD-63/exportAudioSelection.ck) |

## AUD-64

| Capability | Example |
| --- | --- |
| AUD-64.01 | [reuseAudioEffect.ck](AUD-64/reuseAudioEffect.ck) |
| AUD-64.02 | [chainAudioEffects.ck](AUD-64/chainAudioEffects.ck) |
| AUD-64.03 | [bypassAudioEffect.ck](AUD-64/bypassAudioEffect.ck) |
| AUD-64.04 | [reorderAudioEffects.ck](AUD-64/reorderAudioEffects.ck) |

## GIM-30

| Capability | Example |
| --- | --- |
| GIM-30.01 | [importRasterImage.ck](GIM-30/importRasterImage.ck) |
| GIM-30.02 | [exportRasterImage.ck](GIM-30/exportRasterImage.ck) |
| GIM-30.03 | [convertRasterFile.ck](GIM-30/convertRasterFile.ck) |
| GIM-30.04 | [importRasterLayers.ck](GIM-30/importRasterLayers.ck) |
| GIM-30.05 | [importMultipageTiff.ck](GIM-30/importMultipageTiff.ck) |
| GIM-30.06 | [exportMultipageTiff.ck](GIM-30/exportMultipageTiff.ck) |
| GIM-30.07 | [importAnimatedRaster.ck](GIM-30/importAnimatedRaster.ck) |
| GIM-30.08 | [exportAnimatedRaster.ck](GIM-30/exportAnimatedRaster.ck) |
| GIM-30.09 | [compressRasterTiff.ck](GIM-30/compressRasterTiff.ck) |
| GIM-30.10 | [setJpegQuality.ck](GIM-30/setJpegQuality.ck) |
| GIM-30.11 | [preserveRasterTransparency.ck](GIM-30/preserveRasterTransparency.ck) |
| GIM-30.12 | [exportSelectedLayers.ck](GIM-30/exportSelectedLayers.ck) |
| GIM-30.13 | [detectRasterFormat.ck](GIM-30/detectRasterFormat.ck) |
| GIM-30.14 | [validateRasterFile.ck](GIM-30/validateRasterFile.ck) |

## GIM-31

| Capability | Example |
| --- | --- |
| GIM-31.01 | [readRasterExif.ck](GIM-31/readRasterExif.ck) |
| GIM-31.02 | [writeRasterExif.ck](GIM-31/writeRasterExif.ck) |
| GIM-31.03 | [readRasterIptc.ck](GIM-31/readRasterIptc.ck) |
| GIM-31.04 | [writeRasterIptc.ck](GIM-31/writeRasterIptc.ck) |
| GIM-31.05 | [readRasterXmp.ck](GIM-31/readRasterXmp.ck) |
| GIM-31.06 | [writeRasterXmp.ck](GIM-31/writeRasterXmp.ck) |
| GIM-31.07 | [removeRasterProfile.ck](GIM-31/removeRasterProfile.ck) |
| GIM-31.08 | [preserveRasterProfiles.ck](GIM-31/preserveRasterProfiles.ck) |
| GIM-31.09 | [writeCustomRasterMetadata.ck](GIM-31/writeCustomRasterMetadata.ck) |
| GIM-31.10 | [applyRasterOrientation.ck](GIM-31/applyRasterOrientation.ck) |
| GIM-31.11 | [setRasterDpi.ck](GIM-31/setRasterDpi.ck) |
| GIM-31.12 | [setRasterResolutionUnits.ck](GIM-31/setRasterResolutionUnits.ck) |

## GIM-32

| Capability | Example |
| --- | --- |
| GIM-32.01 | [createRasterEffect.ck](GIM-32/createRasterEffect.ck) |
| GIM-32.02 | [assignEffectToLayer.ck](GIM-32/assignEffectToLayer.ck) |
| GIM-32.03 | [editEffectParameters.ck](GIM-32/editEffectParameters.ck) |
| GIM-32.04 | [enableRasterEffect.ck](GIM-32/enableRasterEffect.ck) |
| GIM-32.05 | [disableRasterEffect.ck](GIM-32/disableRasterEffect.ck) |
| GIM-32.06 | [reorderRasterEffects.ck](GIM-32/reorderRasterEffects.ck) |
| GIM-32.07 | [removeRasterEffect.ck](GIM-32/removeRasterEffect.ck) |
| GIM-32.08 | [chainRasterEffects.ck](GIM-32/chainRasterEffects.ck) |
| GIM-32.09 | [bakeRasterEffects.ck](GIM-32/bakeRasterEffects.ck) |
| GIM-32.10 | [setRasterEffectOpacity.ck](GIM-32/setRasterEffectOpacity.ck) |
| GIM-32.11 | [blendRasterEffect.ck](GIM-32/blendRasterEffect.ck) |
| GIM-32.12 | [maskRasterEffect.ck](GIM-32/maskRasterEffect.ck) |

## GLX-26

| Capability | Example |
| --- | --- |
| GLX-26.01 | [exportEditableVector.ck](GLX-26/exportEditableVector.ck) |
| GLX-26.02 | [exportSmilAnimation.ck](GLX-26/exportSmilAnimation.ck) |
| GLX-26.03 | [exportLottieAnimation.ck](GLX-26/exportLottieAnimation.ck) |
| GLX-26.04 | [exportTgsAnimation.ck](GLX-26/exportTgsAnimation.ck) |
| GLX-26.06 | [exportAndroidVector.ck](GLX-26/exportAndroidVector.ck) |
| GLX-26.07 | [exportAndroidAnimation.ck](GLX-26/exportAndroidAnimation.ck) |
| GLX-26.10 | [exportVectorGif.ck](GLX-26/exportVectorGif.ck) |
| GLX-26.11 | [exportVectorWebp.ck](GLX-26/exportVectorWebp.ck) |
| GLX-26.12 | [renderVectorFrame.ck](GLX-26/renderVectorFrame.ck) |
| GLX-26.13 | [renderVectorSequence.ck](GLX-26/renderVectorSequence.ck) |
| GLX-26.14 | [renderVectorSpritesheet.ck](GLX-26/renderVectorSpritesheet.ck) |
| GLX-26.15 | [exportVectorMovie.ck](GLX-26/exportVectorMovie.ck) |

## GLX-27

| Capability | Example |
| --- | --- |
| GLX-27.01 | [checkVectorExportCompatibility.ck](GLX-27/checkVectorExportCompatibility.ck) |
| GLX-27.02 | [checkVectorFormatRestrictions.ck](GLX-27/checkVectorFormatRestrictions.ck) |
| GLX-27.03 | [reportVectorExportDiagnostic.ck](GLX-27/reportVectorExportDiagnostic.ck) |

## KDN-85

| Capability | Example |
| --- | --- |
| KDN-85.01 | [chooseVideoCodec.ck](KDN-85/chooseVideoCodec.ck) |
| KDN-85.02 | [chooseVideoContainer.ck](KDN-85/chooseVideoContainer.ck) |
| KDN-85.03 | [setVideoExportResolution.ck](KDN-85/setVideoExportResolution.ck) |
| KDN-85.04 | [setVideoCrf.ck](KDN-85/setVideoCrf.ck) |
| KDN-85.05 | [setVideoBitrate.ck](KDN-85/setVideoBitrate.ck) |

## KDN-86

| Capability | Example |
| --- | --- |
| KDN-86.01 | [encodeVideoTwoPass.ck](KDN-86/encodeVideoTwoPass.ck) |
| KDN-86.03 | [setVideoEncoderThreads.ck](KDN-86/setVideoEncoderThreads.ck) |

## KDN-87

| Capability | Example |
| --- | --- |
| KDN-87.01 | [exportSeparateVideoAudio.ck](KDN-87/exportSeparateVideoAudio.ck) |
| KDN-87.02 | [exportVideoWithoutAudio.ck](KDN-87/exportVideoWithoutAudio.ck) |
| KDN-87.03 | [exportSubtitleSidecar.ck](KDN-87/exportSubtitleSidecar.ck) |
| KDN-87.04 | [exportCombinedVideoAudio.ck](KDN-87/exportCombinedVideoAudio.ck) |

## KDN-88

| Capability | Example |
| --- | --- |
| KDN-88.01 | [exportVideoFrames.ck](KDN-88/exportVideoFrames.ck) |
| KDN-88.02 | [exportTransparentVideoFrame.ck](KDN-88/exportTransparentVideoFrame.ck) |
| KDN-88.03 | [numberExportedVideoFrames.ck](KDN-88/numberExportedVideoFrames.ck) |

## KDN-90

| Capability | Example |
| --- | --- |
| KDN-90.01 | [reorderVideoEffects.ck](KDN-90/reorderVideoEffects.ck) |
| KDN-90.02 | [toggleVideoEffect.ck](KDN-90/toggleVideoEffect.ck) |
| KDN-90.03 | [bypassVideoChain.ck](KDN-90/bypassVideoChain.ck) |
| KDN-90.04 | [chainVideoEffects.ck](KDN-90/chainVideoEffects.ck) |

## KDN-91

| Capability | Example |
| --- | --- |
| KDN-91.01 | [keyframeVideoEffect.ck](KDN-91/keyframeVideoEffect.ck) |

## MXML-01

| Capability | Example |
| --- | --- |
| MXML-01.01 | [createMusicScore.ck](MXML-01/createMusicScore.ck) |
| MXML-01.02 | [groupScoreParts.ck](MXML-01/groupScoreParts.ck) |
| MXML-01.03 | [addScoreParts.ck](MXML-01/addScoreParts.ck) |
| MXML-01.04 | [addScoreMeasures.ck](MXML-01/addScoreMeasures.ck) |
| MXML-01.05 | [organizeScoreVoices.ck](MXML-01/organizeScoreVoices.ck) |
| MXML-01.06 | [assignScoreStaffInstrument.ck](MXML-01/assignScoreStaffInstrument.ck) |

## MXML-02

| Capability | Example |
| --- | --- |
| MXML-02.01 | [setScorePitch.ck](MXML-02/setScorePitch.ck) |
| MXML-02.02 | [shiftScoreOctave.ck](MXML-02/shiftScoreOctave.ck) |
| MXML-02.03 | [setScoreAccidental.ck](MXML-02/setScoreAccidental.ck) |
| MXML-02.04 | [addRationalScoreDurations.ck](MXML-02/addRationalScoreDurations.ck) |
| MXML-02.05 | [insertScoreRest.ck](MXML-02/insertScoreRest.ck) |

## MXML-03

| Capability | Example |
| --- | --- |
| MXML-03.01 | [buildScoreChord.ck](MXML-03/buildScoreChord.ck) |
| MXML-03.02 | [alignSimultaneousScoreNotes.ck](MXML-03/alignSimultaneousScoreNotes.ck) |
| MXML-03.03 | [writeIndependentScoreVoices.ck](MXML-03/writeIndependentScoreVoices.ck) |

## MXML-04

| Capability | Example |
| --- | --- |
| MXML-04.01 | [setScoreMeter.ck](MXML-04/setScoreMeter.ck) |
| MXML-04.02 | [dotScoreRhythm.ck](MXML-04/dotScoreRhythm.ck) |
| MXML-04.03 | [notateScoreTuplet.ck](MXML-04/notateScoreTuplet.ck) |
| MXML-04.04 | [setNotatedScoreRhythm.ck](MXML-04/setNotatedScoreRhythm.ck) |

## MXML-05

| Capability | Example |
| --- | --- |
| MXML-05.01 | [setScoreKeySignature.ck](MXML-05/setScoreKeySignature.ck) |
| MXML-05.02 | [assignScoreClefs.ck](MXML-05/assignScoreClefs.ck) |
| MXML-05.03 | [transposeScoreStaff.ck](MXML-05/transposeScoreStaff.ck) |

## MXML-06

| Capability | Example |
| --- | --- |
| MXML-06.01 | [setScoreTempo.ck](MXML-06/setScoreTempo.ck) |
| MXML-06.02 | [mapScoreTempoChanges.ck](MXML-06/mapScoreTempoChanges.ck) |
| MXML-06.03 | [markScoreRubato.ck](MXML-06/markScoreRubato.ck) |

## MXML-07

| Capability | Example |
| --- | --- |
| MXML-07.01 | [markScoreDynamics.ck](MXML-07/markScoreDynamics.ck) |
| MXML-07.02 | [markScoreArticulation.ck](MXML-07/markScoreArticulation.ck) |
| MXML-07.03 | [markScoreOrnament.ck](MXML-07/markScoreOrnament.ck) |

## MXML-08

| Capability | Example |
| --- | --- |
| MXML-08.01 | [tieScoreNotes.ck](MXML-08/tieScoreNotes.ck) |
| MXML-08.02 | [slurScorePhrase.ck](MXML-08/slurScorePhrase.ck) |

## MXML-09

| Capability | Example |
| --- | --- |
| MXML-09.01 | [repeatScoreMeasures.ck](MXML-09/repeatScoreMeasures.ck) |
| MXML-09.02 | [setAlternateScoreEndings.ck](MXML-09/setAlternateScoreEndings.ck) |
| MXML-09.03 | [markScoreCoda.ck](MXML-09/markScoreCoda.ck) |
| MXML-09.04 | [markScoreSegno.ck](MXML-09/markScoreSegno.ck) |

## MXML-10

| Capability | Example |
| --- | --- |
| MXML-10.01 | [addScoreLyricSyllable.ck](MXML-10/addScoreLyricSyllable.ck) |
| MXML-10.02 | [annotateScoreChordSymbol.ck](MXML-10/annotateScoreChordSymbol.ck) |
| MXML-10.03 | [addScoreTextDirection.ck](MXML-10/addScoreTextDirection.ck) |

## MXML-11

| Capability | Example |
| --- | --- |
| MXML-11.01 | [insertScoreElement.ck](MXML-11/insertScoreElement.ck) |
| MXML-11.02 | [replaceScoreNote.ck](MXML-11/replaceScoreNote.ck) |
| MXML-11.03 | [queryScoreNote.ck](MXML-11/queryScoreNote.ck) |
| MXML-11.04 | [removeScoreNote.ck](MXML-11/removeScoreNote.ck) |

## MXML-C

| Capability | Example |
| --- | --- |
| MXML-C01 | [importMidiNoteDurations.ck](MXML-C/importMidiNoteDurations.ck) |
| MXML-C02 | [inferScoreRestsFromMidi.ck](MXML-C/inferScoreRestsFromMidi.ck) |
| MXML-C03 | [splitMidiIntoScoreMeasures.ck](MXML-C/splitMidiIntoScoreMeasures.ck) |
| MXML-C04 | [inferScoreChordsFromMidi.ck](MXML-C/inferScoreChordsFromMidi.ck) |
| MXML-C05 | [inferScoreVoicesFromMidi.ck](MXML-C/inferScoreVoicesFromMidi.ck) |
| MXML-C06 | [quantizeMidiForNotation.ck](MXML-C/quantizeMidiForNotation.ck) |
| MXML-C07 | [importMidiKeySignature.ck](MXML-C/importMidiKeySignature.ck) |
| MXML-C08 | [importMidiChannelInstrument.ck](MXML-C/importMidiChannelInstrument.ck) |
| MXML-C09 | [importMidiTempoMeter.ck](MXML-C/importMidiTempoMeter.ck) |
| MXML-C10 | [importMidiVelocity.ck](MXML-C/importMidiVelocity.ck) |
| MXML-C11 | [importMidiPedalController.ck](MXML-C/importMidiPedalController.ck) |
| MXML-C12 | [exportMidiNotePairs.ck](MXML-C/exportMidiNotePairs.ck) |
| MXML-C13 | [convertScoreDurationToTicks.ck](MXML-C/convertScoreDurationToTicks.ck) |
| MXML-C14 | [mergeScoreTiesInMidi.ck](MXML-C/mergeScoreTiesInMidi.ck) |
| MXML-C15 | [exportScoreDynamicsToMidi.ck](MXML-C/exportScoreDynamicsToMidi.ck) |
| MXML-C16 | [gateMidiScoreArticulation.ck](MXML-C/gateMidiScoreArticulation.ck) |
| MXML-C17 | [expandScoreOrnamentToMidi.ck](MXML-C/expandScoreOrnamentToMidi.ck) |
| MXML-C18 | [expandScoreRepeatsForMidi.ck](MXML-C/expandScoreRepeatsForMidi.ck) |
| MXML-C19 | [exportScoreConductorEvents.ck](MXML-C/exportScoreConductorEvents.ck) |
| MXML-C20 | [exportScoreMidiInstrument.ck](MXML-C/exportScoreMidiInstrument.ck) |
| MXML-C21 | [exportScoreMidiController.ck](MXML-C/exportScoreMidiController.ck) |
| MXML-C22 | [scheduleScoreInChucK.ck](MXML-C/scheduleScoreInChucK.ck) |
| MXML-C24 | [customizeScoreMidiPolicy.ck](MXML-C/customizeScoreMidiPolicy.ck) |

## MXML-IO

| Capability | Example |
| --- | --- |
| MXML-IO.01 | [importMusicXml.ck](MXML-IO/importMusicXml.ck) |
| MXML-IO.02 | [exportMusicXml.ck](MXML-IO/exportMusicXml.ck) |
| MXML-IO.03 | [importCompressedMusicXml.ck](MXML-IO/importCompressedMusicXml.ck) |
| MXML-IO.04 | [exportCompressedMusicXml.ck](MXML-IO/exportCompressedMusicXml.ck) |
| MXML-IO.05 | [convertMusicXmlOrientation.ck](MXML-IO/convertMusicXmlOrientation.ck) |
| MXML-IO.06 | [parseMusicXmlInMemory.ck](MXML-IO/parseMusicXmlInMemory.ck) |
| MXML-IO.07 | [exchangeMusicXmlTitles.ck](MXML-IO/exchangeMusicXmlTitles.ck) |
| MXML-IO.08 | [validateMusicXmlPitch.ck](MXML-IO/validateMusicXmlPitch.ck) |
| MXML-IO.09 | [reportMusicConversionLoss.ck](MXML-IO/reportMusicConversionLoss.ck) |

## SCR-64

| Capability | Example |
| --- | --- |
| SCR-64.01 | [exportCompletePdf.ck](SCR-64/exportCompletePdf.ck) |
| SCR-64.02 | [exportPartialPdf.ck](SCR-64/exportPartialPdf.ck) |
| SCR-64.03 | [exportPdfPageRange.ck](SCR-64/exportPdfPageRange.ck) |

## SCR-66

| Capability | Example |
| --- | --- |
| SCR-66.01 | [embedPdfFont.ck](SCR-66/embedPdfFont.ck) |
| SCR-66.02 | [subsetPdfFont.ck](SCR-66/subsetPdfFont.ck) |
| SCR-66.03 | [outlinePdfText.ck](SCR-66/outlinePdfText.ck) |

## SCR-67

| Capability | Example |
| --- | --- |
| SCR-67.01 | [compressPdfStreams.ck](SCR-67/compressPdfStreams.ck) |
| SCR-67.02 | [resamplePdfImage.ck](SCR-67/resamplePdfImage.ck) |
| SCR-67.03 | [choosePdfImageFilter.ck](SCR-67/choosePdfImageFilter.ck) |
| SCR-67.04 | [limitPdfOutputSize.ck](SCR-67/limitPdfOutputSize.ck) |

## SCR-68

| Capability | Example |
| --- | --- |
| SCR-68.01 | [bookmarkPdfPages.ck](SCR-68/bookmarkPdfPages.ck) |
| SCR-68.02 | [linkPdfPages.ck](SCR-68/linkPdfPages.ck) |
| SCR-68.03 | [linkPdfExternalUri.ck](SCR-68/linkPdfExternalUri.ck) |
