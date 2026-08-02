classdef AudioIO
    methods (Static)

        function [signal, fs] = recordLiveAudio(duration, fs, nbits, channels)
            if nargin < 1 || isempty(duration), duration = 2;    end
            if nargin < 2 || isempty(fs),       fs       = 8000; end
            if nargin < 3 || isempty(nbits),    nbits    = 16;   end
            if nargin < 4 || isempty(channels), channels = 1;    end

            recorder = audiorecorder(fs, nbits, channels);

            fprintf('Get ready to speak...\n');
            for c = 3:-1:1
                fprintf('%d...\n', c);
                pause(1);
            end
            fprintf('Recording (%.1f sec) - speak now!\n', duration);

            recordblocking(recorder, duration);

            fprintf('Recording finished.\n');

            signal = getaudiodata(recorder);
        end

        function [signal, fs] = importAudioFile(filename, fsTarget)
            if nargin < 2
                fsTarget = [];
            end

            if ~isfile(filename)
                error('AudioIO:fileNotFound', 'File not found: %s', filename);
            end

            [signal, fs] = audioread(filename);

            if size(signal, 2) > 1
                signal = mean(signal, 2);
            end

            if ~isempty(fsTarget) && fs ~= fsTarget
                signal = resample(signal, fsTarget, fs);
                fs = fsTarget;
            end

            signal = signal(:);
        end

        function playAudio(signal, fs, label, blocking)
            if nargin < 3 || isempty(label),    label    = '';   end
            if nargin < 4 || isempty(blocking), blocking = true; end

            signal = double(signal(:));

            peakVal = max(abs(signal));
            if peakVal > 1
                signal = signal / peakVal;
            end

            if ~isempty(label)
                fprintf('Playing: %s\n', label);
            end

            player = audioplayer(signal, fs);

            if blocking
                playblocking(player);
            else
                play(player);
            end
        end

        function saveAudio(signal, fs, filename)
            signal = double(signal(:));

            peakVal = max(abs(signal));
            if peakVal > 1
                signal = signal / peakVal;
            end

            audiowrite(filename, signal, fs);
            fprintf('Saved audio to %s\n', filename);
        end

    end
end
