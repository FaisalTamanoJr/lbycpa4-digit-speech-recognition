classdef AudioPreprocessing

    methods (Static)

        function [processed, fsOut] = preprocess(signal, fs, options)

            if nargin < 3 || isempty(options)
                options = struct();
            end

            if ~isfield(options, 'fsTarget'), options.fsTarget = 8000; end
            if ~isfield(options, 'applyPreEmphasis'), options.applyPreEmphasis = true; end
            if ~isfield(options, 'preEmphCoeff'), options.preEmphCoeff = 0.97; end
            if ~isfield(options, 'trimSilenceFlag'), options.trimSilenceFlag = true; end
            if ~isfield(options, 'normalize'), options.normalize = true; end
            if ~isfield(options, 'targetPeak'), options.targetPeak = 0.95; end

            signal = double(signal(:));

            if size(signal, 2) > 1
                signal = mean(signal, 2);
            end

            if fs ~= options.fsTarget
                signal = resample(signal, options.fsTarget, fs);
                fs = options.fsTarget;
            end

            signal = signal - mean(signal);

            if options.applyPreEmphasis
                signal = AudioPreprocessing.preEmphasisFilter(signal, options.preEmphCoeff);
            end

            if options.trimSilenceFlag
                signal = AudioPreprocessing.trimSilence(signal, fs);
            end

            if options.normalize
                signal = AudioPreprocessing.normalizeAmplitude(signal, options.targetPeak);
            end

            processed = signal;
            fsOut = fs;
        end

        function y = preEmphasisFilter(signal, coeff)

            if nargin < 2 || isempty(coeff)
                coeff = 0.97;
            end

            y = filter([1 -coeff], 1, signal(:));
        end

        function normalized = normalizeAmplitude(signal, targetPeak)

            if nargin < 2 || isempty(targetPeak)
                targetPeak = 0.95;
            end

            signal = signal(:);
            peakVal = max(abs(signal));

            if peakVal < eps
                normalized = signal;
            else
                normalized = signal * (targetPeak / peakVal);
            end

        end

        function trimmed = trimSilence(signal, fs)
            signal = signal(:);
            frameLen = round(0.02 * fs);

            if frameLen < 1
                frameLen = 1;
            end

            numFrames = max(1, floor(length(signal) / frameLen));
            energies = zeros(numFrames, 1);

            for i = 1:numFrames
                idx = (i - 1) * frameLen + 1:min(length(signal), i * frameLen);
                energies(i) = sum(signal(idx) .^ 2);
            end

            kernel = ones(3, 1) / 3;
            smoothedEnergies = conv(energies, kernel, 'same');

            % Estimate noise floor from the quietest ~20% of frames
            sortedE = sort(smoothedEnergies);
            noiseFloor = mean(sortedE(1:max(1, round(0.2 * numFrames))));

            peakEnergy = max(smoothedEnergies);
            highThreshold = max(0.05 * peakEnergy, 4 * noiseFloor); % confident "core"
            lowThreshold = max(0.01 * peakEnergy, 1.5 * noiseFloor); % quiet edge speech

            coreFrames = find(smoothedEnergies > highThreshold);

            if isempty(coreFrames)
                trimmed = signal;
                return;
            end

            startFrame = coreFrames(1);
            endFrame = coreFrames(end);

            % Walk outward through low-threshold (quiet but real) frames
            while startFrame > 1 && smoothedEnergies(startFrame - 1) > lowThreshold
                startFrame = startFrame - 1;
            end

            while endFrame < numFrames && smoothedEnergies(endFrame + 1) > lowThreshold
                endFrame = endFrame + 1;
            end

            % Small safety pad on top
            padFrames = round(0.03 * fs / frameLen);
            startFrame = max(1, startFrame - padFrames);
            endFrame = min(numFrames, endFrame + padFrames);

            startSample = (startFrame - 1) * frameLen + 1;
            endSample = min(length(signal), endFrame * frameLen);

            trimmed = signal(startSample:endSample);
        end

    end

end
