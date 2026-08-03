# Integration and UI Guide

## What integration means

Integration means connecting the existing modules in the correct order:

```text
AudioIO
  -> AudioPreprocessing
  -> FFTFeatureExtraction
  -> Classification
  -> Display the result
```

The project already contains each major processing module. Your role is to make sure one output is passed correctly to the next module.

## Files added

- `ClassifyLiveDigit.m` — simple command-line integration test.
- `DigitRecognitionUI.m` — complete starter interface.

No existing project file needs to be replaced.

## Setup

1. Copy both `.m` files into the main project folder, beside:
   - `AudioIO.m`
   - `AudioPreprocessing.m`
   - `FFTFeatureExtraction.m`
   - `Classification.m`
   - `TrainClassifier.m`
2. Open that folder as MATLAB's Current Folder.
3. Run `TrainClassifier.m` once.
4. Confirm that `digitModel.mat` appears.
5. Test integration by running:

```matlab
ClassifyLiveDigit
```

6. Open the interface by running:

```matlab
DigitRecognitionUI
```

## UI features included

### Import / Record tab
- Import WAV, MP3, or M4A audio.
- Record one spoken digit for two seconds.
- Analyze button.
- Cancel/Clear button.
- Waveform display.
- Play, pause/resume, and stop controls.
- Playback timestamp.

### Results tab
- Predicted digit.
- Detected speech start and end timestamp.
- Processed or cut speech waveform.
- Play, pause/resume, and stop controls.
- Playback timestamp.
- Euclidean distance from every digit template.
- Upload New File button.

## What to explain during the presentation

> My integration module connects the audio input, preprocessing, FFT feature extraction, and Euclidean-distance classifier. The UI allows the user to import or record one digit, view and play the waveform, analyze the audio, and see the predicted digit and detected speech segment.
