classdef AudioPreprocessing
    methods (Static)

        function [processed, fsOut] = preprocess(signal, fs, options)
            if nargin < 3 || isempty(options)
                options = struct();
            end
            if ~isfield(options, 'fsTarget'),         options.fsTarget = 8000;         end
            if ~isfield(options, 'applyPreEmphasis'), options.applyPreEmphasis = true;  end
            if ~isfield(options, 'preEmphCoeff'),     options.preEmphCoeff = 0.97;      end
            if ~isfield(options, 'trimSilenceFlag'),  options.trimSilenceFlag = true;   end
            if ~isfield(options, 'normalize'),        options.normalize = true;         end
            if ~isfield(options, 'targetPeak'),       options.targetPeak = 0.95;        end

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
                idx = (i-1)*frameLen + 1 : min(length(signal), i*frameLen);
                energies(i) = sum(signal(idx).^2);
            end

            threshold = 0.05 * max(energies);
            activeFrames = find(energies > threshold);

            if isempty(activeFrames)
                trimmed = signal;
                return;
            end

            startSample = (activeFrames(1) - 1) * frameLen + 1;
            endSample   = min(length(signal), activeFrames(end) * frameLen);

            trimmed = signal(startSample:endSample);
        end

    end
end
