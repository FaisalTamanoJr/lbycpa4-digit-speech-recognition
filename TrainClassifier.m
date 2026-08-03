clc; clear; close all;

trainingRoot = 'audio_recordings';
fsTarget     = 8000;

options.fsTarget         = fsTarget;
options.applyPreEmphasis = true;
options.preEmphCoeff     = 0.97;
options.trimSilenceFlag  = true;
options.normalize        = true;
options.targetPeak       = 0.95;

trainingFeatures = {};
labels = [];

fprintf('=== Scanning training data in "%s" ===\n', trainingRoot);

for digit = 0:9
    digitFolder = fullfile(trainingRoot, num2str(digit));
    if ~isfolder(digitFolder)
        fprintf('  Skipping digit %d (no folder found)\n', digit);
        continue;
    end

    % grab everything regardless of format
    extensions = {'*.wav', '*.m4a', '*.mp3'};
    files = [];
    for e = 1:numel(extensions)
        files = [files; dir(fullfile(digitFolder, extensions{e}))]; %#ok<AGROW>
    end
    fprintf('  Digit %d: %d file(s)\n', digit, numel(files));

    for k = 1:numel(files)
        filePath = fullfile(digitFolder, files(k).name);

        % import, clean up, get features
        [rawSignal, fsRaw] = AudioIO.importAudioFile(filePath);
        [processedSignal, fsProcessed] = AudioPreprocessing.preprocess(rawSignal, fsRaw, options);
        features = FFTFeatureExtraction.extract(processedSignal, fsProcessed, false);

        trainingFeatures{end+1} = features; %#ok<SAGROW>
        labels(end+1) = digit;              %#ok<SAGROW>
    end
end

if isempty(trainingFeatures)
    error('TrainClassifier:noData', 'No training recordings found under "%s".', trainingRoot);
end

fprintf('\n=== Training model ===\n');
model = Classification.trainModel(trainingFeatures, labels);
Classification.saveModel(model, 'digitModel.mat');

fprintf('\nDone. Use ClassifyLiveDigit.m to test recognition against this model.\n');