clc; clear; close all;

fsTarget       = 8000;
recordDuration = 2;

fprintf('=== STEP 1: Live Recording ===\n');
[rawSignal, fsRecorded] = AudioIO.recordLiveAudio(recordDuration, fsTarget, 16, 1);

fprintf('\n=== STEP 2: Playback of Raw Recording ===\n');
AudioIO.playAudio(rawSignal, fsRecorded, 'Raw recording');

fprintf('\n=== STEP 3: Preprocessing ===\n');
options.fsTarget         = fsTarget;
options.applyPreEmphasis = true;
options.preEmphCoeff     = 0.97;
options.trimSilenceFlag  = true;
options.normalize        = true;
options.targetPeak       = 0.95;

[processedSignal, fsProcessed] = AudioPreprocessing.preprocess(rawSignal, fsRecorded, options);

fprintf('Raw length:       %d samples (%.2f sec)\n', ...
    length(rawSignal), length(rawSignal)/fsRecorded);
fprintf('Processed length: %d samples (%.2f sec)\n', ...
    length(processedSignal), length(processedSignal)/fsProcessed);


fprintf('\n=== STEP 4: FFT Feature Extraction ===\n');

features = FFTFeatureExtraction.extract( ...
    processedSignal, ...
    fsProcessed, ...
    true);

fprintf('\n=== STEP 5: Playback of Preprocessed Recording ===\n');
AudioIO.playAudio(processedSignal, fsProcessed, 'Preprocessed recording');

figure;
subplot(2,1,1);
t1 = (0:length(rawSignal)-1) / fsRecorded;
plot(t1, rawSignal);
title('Raw Recording'); xlabel('Time (s)'); ylabel('Amplitude'); grid on;

subplot(2,1,2);
t2 = (0:length(processedSignal)-1) / fsProcessed;
plot(t2, processedSignal);
title('Preprocessed Recording'); xlabel('Time (s)'); ylabel('Amplitude'); grid on;

fprintf('\n=== STEP 6: Saving Recordings ===\n');
AudioIO.saveAudio(rawSignal, fsRecorded, 'raw_recording.wav');
AudioIO.saveAudio(processedSignal, fsProcessed, 'processed_recording.wav');
