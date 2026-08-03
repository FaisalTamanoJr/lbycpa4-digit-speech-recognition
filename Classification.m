
classdef Classification
    methods (Static)

        function vec = featureVector(features)
            % just flattening the feature struct into a vector so we can actually do math with it (distances, normalization, etc)
            vec = [ ...
                features.dominantFrequency, ...
                features.peakMagnitude, ...
                features.spectralCentroid, ...
                features.spectralBandwidth, ...
                features.energy, ...
                features.rms ...
            ];
        end

        function model = trainModel(trainingFeatures, labels)
            % labels - digit each recording actually is (0-9)

            numSamples = numel(trainingFeatures);
            if numSamples ~= numel(labels)
                error('Classification:sizeMismatch', ...
                    'trainingFeatures and labels must have the same length.');
            end

            numDims = numel(Classification.featureVector(trainingFeatures{1}));
            featMatrix = zeros(numSamples, numDims);

            for i = 1:numSamples
                featMatrix(i, :) = Classification.featureVector(trainingFeatures{i});
            end

            mu = mean(featMatrix, 1);
            sigma = std(featMatrix, 0, 1);
            sigma(sigma < eps) = 1;  % just in case a feature has zero variance

            normFeat = (featMatrix - mu) ./ sigma;

            digits = unique(labels(:))';
            numClasses = numel(digits);
            centroids = zeros(numClasses, numDims);

            for i = 1:numClasses
                idx = (labels == digits(i));
                centroids(i, :) = mean(normFeat(idx, :), 1);
            end

            model.mu        = mu;
            model.sigma     = sigma;
            model.centroids = centroids;
            model.digits    = digits;

            fprintf('Trained model on %d samples across %d digit classes.\n', ...
                numSamples, numClasses);
        end

        function [predictedDigit, distances] = classify(features, model)
            % nearest centroid classification - normalize the incoming features the same way as training, then just pick whichever digit template is closest (euclidean distance)

            vec = Classification.featureVector(features);
            normVec = (vec - model.mu) ./ model.sigma;

            numClasses = size(model.centroids, 1);
            distances = zeros(numClasses, 1);

            for i = 1:numClasses
                diffVec = normVec - model.centroids(i, :);
                distances(i) = sqrt(sum(diffVec .^ 2));
            end

            [~, minIdx] = min(distances);
            predictedDigit = model.digits(minIdx);
        end

        function displayResult(predictedDigit, distances, model)
            % quick printout, mostly for testing/debugging
            fprintf('\n========== CLASSIFICATION RESULT ==========\n');
            fprintf('Predicted Digit: %d\n\n', predictedDigit);

            [sortedDist, sortIdx] = sort(distances);
            fprintf('Distance to each digit template (closest first):\n');
            for i = 1:length(sortedDist)
                fprintf('  Digit %d : %.4f\n', model.digits(sortIdx(i)), sortedDist(i));
            end
            fprintf('=============================================\n');
        end

        function saveModel(model, filename)
            if nargin < 2 || isempty(filename)
                filename = 'digitModel.mat';
            end
            save(filename, 'model');
            fprintf('Saved trained model to %s\n', filename);
        end

        function model = loadModel(filename)
            if nargin < 1 || isempty(filename)
                filename = 'digitModel.mat';
            end
            if ~isfile(filename)
                error('Classification:fileNotFound', 'Model file not found: %s', filename);
            end
            loaded = load(filename, 'model');
            model = loaded.model;
        end

    end
end