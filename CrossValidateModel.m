%% CrossValidateModel.m
% K-fold stratified cross-validation for the digit speech recognition
% pipeline. Reuses AudioIO / AudioPreprocessing / FFTFeatureExtraction /
% Classification exactly as TrainClassifier.m does, but instead of
% training one model on everything, it holds out folds, retrains, and
% scores predictions against ground truth. Prints overall accuracy,
% per-digit accuracy, and a confusion matrix.
%
% Run this whenever you change the feature extraction or classifier and
% want a real accuracy number instead of judging from live-mic demos.

clc;
clear;
close all;

%% ---- Config ----
trainingRoot = 'audio_recordings';
fsTarget     = 8000;
K            = 5;      % number of folds
randSeed     = 42;      % fixed seed so runs are comparable across changes

options.fsTarget         = fsTarget;
options.applyPreEmphasis = true;
options.preEmphCoeff     = 0.97;
options.trimSilenceFlag  = true;
options.normalize        = true;
options.targetPeak       = 0.95;

digitSet = 0:9;

%% ---- Step 1: scan + extract features once (same loop as TrainClassifier.m) ----
allFeatures = {};
allLabels   = [];

fprintf('=== Scanning training data in "%s" ===\n', trainingRoot);

for digit = digitSet
    digitFolder = fullfile(trainingRoot, num2str(digit));
    if ~isfolder(digitFolder)
        fprintf('  Skipping digit %d (no folder found)\n', digit);
        continue;
    end

    extensions = {'*.wav', '*.m4a', '*.mp3'};
    files = [];
    for e = 1:numel(extensions)
        files = [files; dir(fullfile(digitFolder, extensions{e}))]; %#ok<AGROW>
    end
    fprintf('  Digit %d: %d file(s)\n', digit, numel(files));

    for k = 1:numel(files)
        filePath = fullfile(digitFolder, files(k).name);

        [rawSignal, fsRaw] = AudioIO.importAudioFile(filePath);
        [processedSignal, fsProcessed] = AudioPreprocessing.preprocess(rawSignal, fsRaw, options);
        features = FFTFeatureExtraction.extract(processedSignal, fsProcessed, false);

        allFeatures{end+1} = features; %#ok<SAGROW>
        allLabels(end+1)   = digit;    %#ok<SAGROW>
    end
end

if isempty(allFeatures)
    error('CrossValidateModel:noData', 'No training recordings found under "%s".', trainingRoot);
end

numSamples = numel(allFeatures);
fprintf('\n=== Loaded %d samples across %d digit classes ===\n', ...
    numSamples, numel(unique(allLabels)));

%% ---- Step 2: warn about classes too small to fold ----
for digit = digitSet
    n = sum(allLabels == digit);
    if n > 0 && n < K
        fprintf('  Warning: digit %d has only %d sample(s), fewer than K=%d folds.\n', ...
            digit, n, K);
    end
end

%% ---- Step 3: build stratified fold assignment ----
% Each class's samples are shuffled and dealt round-robin into folds so
% every fold has a proportional mix of digits, not just whatever order
% the files happened to be scanned in.
rng(randSeed);
foldOf = zeros(1, numSamples);

for digit = digitSet
    idx = find(allLabels == digit);
    if isempty(idx)
        continue;
    end
    idx = idx(randperm(numel(idx)));
    foldOf(idx) = mod((0:numel(idx)-1), K) + 1;
end

%% ---- Step 4: run the folds ----
predictions = nan(1, numSamples);

fprintf('\n=== Running %d-fold cross-validation ===\n', K);

for fold = 1:K
    testIdx  = find(foldOf == fold);
    trainIdx = find(foldOf ~= fold);

    if isempty(testIdx)
        continue;
    end

    fprintf('  Fold %d/%d: %d train, %d test... ', fold, K, numel(trainIdx), numel(testIdx));

    model = Classification.trainModel(allFeatures(trainIdx), allLabels(trainIdx));

    for i = testIdx
        pred = Classification.classify(allFeatures{i}, model);
        predictions(i) = pred;
    end

    foldAcc = mean(predictions(testIdx) == allLabels(testIdx));
    fprintf('accuracy = %.1f%%\n', foldAcc * 100);
end

if any(isnan(predictions))
    error('CrossValidateModel:missedSamples', ...
        'Some samples were never assigned to a test fold - check fold logic.');
end

%% ---- Step 5: overall + per-digit accuracy ----
overallAcc = mean(predictions == allLabels);

fprintf('\n========== CROSS-VALIDATION RESULTS ==========\n');
fprintf('Overall accuracy: %.2f%% (%d/%d correct)\n', ...
    overallAcc * 100, sum(predictions == allLabels), numSamples);

fprintf('\nPer-digit accuracy:\n');
for digit = digitSet
    idx = (allLabels == digit);
    n = sum(idx);
    if n == 0
        continue;
    end
    acc = mean(predictions(idx) == allLabels(idx));
    fprintf('  Digit %d : %.1f%%  (n=%d)\n', digit, acc * 100, n);
end

%% ---- Step 6: confusion matrix ----
presentDigits = digitSet(arrayfun(@(d) any(allLabels == d), digitSet));
C = confusionmat(allLabels, predictions, 'Order', presentDigits);

fprintf('\nConfusion matrix (rows = true digit, cols = predicted digit):\n');
fprintf('       ');
fprintf('%6d', presentDigits);
fprintf('\n');
for r = 1:numel(presentDigits)
    fprintf('true %d:', presentDigits(r));
    fprintf('%6d', C(r, :));
    fprintf('\n');
end
fprintf('===============================================\n');

figure('Name', 'Cross-Validation Confusion Matrix');
if exist('confusionchart', 'file') == 2
    confusionchart(C, presentDigits, ...
        'Title', sprintf('Digit Recognition CV Confusion Matrix (Acc = %.1f%%)', overallAcc * 100), ...
        'RowSummary', 'row-normalized', ...
        'ColumnSummary', 'column-normalized');
else
    imagesc(C);
    colorbar;
    colormap('parula');
    set(gca, 'XTick', 1:numel(presentDigits), 'XTickLabel', presentDigits, ...
             'YTick', 1:numel(presentDigits), 'YTickLabel', presentDigits);
    xlabel('Predicted digit');
    ylabel('True digit');
    title(sprintf('Digit Recognition CV Confusion Matrix (Acc = %.1f%%)', overallAcc * 100));
    for r = 1:size(C,1)
        for c = 1:size(C,2)
            text(c, r, num2str(C(r,c)), 'HorizontalAlignment', 'center');
        end
    end
end

fprintf('\nDone. Compare this accuracy/confusion matrix before and after any\n');
fprintf('changes to FFTFeatureExtraction.m or Classification.m.\n');
