classdef FFTFeatureExtraction
    methods (Static)

        function features = extract(signal, fs, showPlot)

            if nargin < 3
                showPlot = false;
            end

            signal = signal(:);

            signal = signal - mean(signal);

         
            signal = signal ./ (max(abs(signal)) + eps);

        
            signal = signal .* hamming(length(signal));
            NFFT = max(1024, 2^nextpow2(length(signal)));
            fftResult = fft(signal, NFFT);

            N = NFFT;

            magnitude = abs(fftResult);

            % Log spectrum
            magnitude = log(magnitude + 1);
            
            % Normalize spectrum
            magnitude = magnitude ./ (max(magnitude) + eps);

            half = floor(N/2);

            magnitude = magnitude(1:half);
            frequency = (0:half-1) * fs / N;

            % Keep only speech frequencies
            idx = frequency <= 3400;

            frequency = frequency(idx);
            magnitude = magnitude(idx);

            [peakMagnitude,index] = max(magnitude);
            dominantFrequency = frequency(index);

 

            spectralCentroid = sum(frequency'.*magnitude) / sum(magnitude);

            spectralBandwidth = sqrt( ...
                sum(((frequency'-spectralCentroid).^2).*magnitude) ...
                / sum(magnitude));


            signalEnergy = sum(signal.^2);

            rmsValue = sqrt(mean(signal.^2));

            %% feature storage thingy

            features.dominantFrequency = dominantFrequency;
            features.peakMagnitude     = peakMagnitude;
            features.spectralCentroid  = spectralCentroid;
            features.spectralBandwidth = spectralBandwidth;
            features.energy            = signalEnergy;
            features.rms               = rmsValue;
            % First 128 FFT bins
            numBins = min(128, length(magnitude));
            features.fftBins = magnitude(1:numBins);
            %% disp

            fprintf('\n========== FFT FEATURES ==========\n');
            fprintf('Dominant Frequency : %.2f Hz\n', dominantFrequency);
            fprintf('Peak Magnitude     : %.2f\n', peakMagnitude);
            fprintf('Spectral Centroid  : %.2f Hz\n', spectralCentroid);
            fprintf('Spectral Bandwidth : %.2f Hz\n', spectralBandwidth);
            fprintf('Energy             : %.2f\n', signalEnergy);
            fprintf('RMS                : %.4f\n', rmsValue);

            %% plot

            if showPlot

                figure;
                plot(frequency,magnitude,'LineWidth',1.5);
                grid on;

                xlabel('Frequency (Hz)');
                ylabel('Magnitude');
                title('FFT Magnitude Spectrum');

                xlim([0 fs/2]);

            end

        end

    end
end
