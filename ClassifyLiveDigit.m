%% ClassifyLiveDigit.m
% End-to-end integration test for the digit speech recognition project.
% Run TrainClassifier.m once before running this script.

clc;
clear;
close all;

fsTarget = 8000;
recordDuration = 2;
modelFile = 'digitModel.mat';

if ~isfile(modelFile)
    error(['The trained model was not found. Run TrainClassifier.m first ' ...
           'to create digitModel.mat.']);
end

fprintf('=== Loading trained model ===\n');
model = Classification.loadModel(modelFile);

fprintf('\n=== Recording one spoken digit ===\n');
[rawSignal, fsRecorded] = AudioIO.recordLiveAudio( ...
    recordDuration, fsTarget, 16, 1);

options.fsTarget         = fsTarget;
options.applyPreEmphasis = true;
options.preEmphCoeff     = 0.97;
options.trimSilenceFlag  = true;
options.normalize        = true;
options.targetPeak       = 0.95;

fprintf('\n=== Preprocessing ===\n');
[processedSignal, fsProcessed] = AudioPreprocessing.preprocess( ...
    rawSignal, fsRecorded, options);

if isempty(processedSignal) || max(abs(processedSignal)) < eps
    error('No usable speech was detected. Please record again.');
end

fprintf('\n=== Extracting FFT and energy features ===\n');
features = FFTFeatureExtraction.extract( ...
    processedSignal, fsProcessed, true);

fprintf('\n=== Classifying ===\n');
[predictedDigit, distances] = Classification.classify(features, model);
Classification.displayResult(predictedDigit, distances, model);

figure('Name', 'Digit Recognition Integration Test');

subplot(2, 1, 1);
tRaw = (0:length(rawSignal)-1) / fsRecorded;
plot(tRaw, rawSignal);
grid on;
title('Raw Recording');
xlabel('Time (seconds)');
ylabel('Amplitude');

subplot(2, 1, 2);
tProcessed = (0:length(processedSignal)-1) / fsProcessed;
plot(tProcessed, processedSignal);
grid on;
title(sprintf('Processed Recording - Predicted Digit: %d', predictedDigit));
xlabel('Time (seconds)');
ylabel('Amplitude');
