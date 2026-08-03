function DigitRecognitionUI
%DIGITRECOGNITIONUI User interface for the digit speech recognition project.
%
% Before opening the UI:
%   1. Put this file in the same folder as the existing MATLAB files.
%   2. Run TrainClassifier.m once to create digitModel.mat.
%   3. Run this command in MATLAB:
%          DigitRecognitionUI
%
% The UI integrates these existing project modules:
%   AudioIO -> AudioPreprocessing -> FFTFeatureExtraction -> Classification

    %% Application state
    rawSignal = [];
    rawFs = [];
    processedSignal = [];
    processedFs = [];
    loadedName = '';
    model = [];

    inputPlayer = [];
    resultPlayer = [];

    projectFolder = fileparts(mfilename('fullpath'));
    modelFile = fullfile(projectFolder, 'digitModel.mat');

    % Make sure the project classes in this folder can be found.
    addpath(projectFolder);

    %% Main window
    fig = uifigure( ...
        'Name', 'Speech Recognition of Digits (0-9)', ...
        'Position', [100 80 1080 700], ...
        'CloseRequestFcn', @closeApplication);

    mainGrid = uigridlayout(fig, [2 1]);
    mainGrid.RowHeight = {'1x', 34};
    mainGrid.Padding = [10 10 10 8];

    tabs = uitabgroup(mainGrid);
    tabs.Layout.Row = 1;

    inputTab = uitab(tabs, 'Title', 'Import / Record');
    resultsTab = uitab(tabs, 'Title', 'Results');

    statusLabel = uilabel(mainGrid, ...
        'Text', 'Starting application...', ...
        'HorizontalAlignment', 'left');
    statusLabel.Layout.Row = 2;

    %% Input tab
    inputGrid = uigridlayout(inputTab, [5 1]);
    inputGrid.RowHeight = {55, 52, '1x', 50, 34};
    inputGrid.Padding = [10 10 10 10];

    inputButtons = uigridlayout(inputGrid, [1 4]);
    inputButtons.Layout.Row = 1;
    inputButtons.ColumnWidth = {'1x', '1x', '1x', '1x'};

    importButton = uibutton(inputButtons, 'push', ...
        'Text', 'Import Audio File', ...
        'ButtonPushedFcn', @importAudio);

    recordButton = uibutton(inputButtons, 'push', ...
        'Text', 'Record One Digit', ...
        'ButtonPushedFcn', @recordDigit);

    analyzeButton = uibutton(inputButtons, 'push', ...
        'Text', 'Analyze', ...
        'Enable', 'off', ...
        'ButtonPushedFcn', @analyzeAudio);

    cancelButton = uibutton(inputButtons, 'push', ...
        'Text', 'Cancel / Clear', ...
        'ButtonPushedFcn', @clearAudio);

    recordingStatusLabel = uilabel(inputGrid, ...
    'Text', 'Ready to record one spoken digit', ...
    'HorizontalAlignment', 'center', ...
    'FontSize', 24, ...
    'FontWeight', 'bold');

    recordingStatusLabel.Layout.Row = 2;

    inputAxes = uiaxes(inputGrid);
    inputAxes.Layout.Row = 3;
    title(inputAxes, 'No audio loaded');
    xlabel(inputAxes, 'Time (seconds)');
    ylabel(inputAxes, 'Amplitude');
    grid(inputAxes, 'on');

    inputTransport = uigridlayout(inputGrid, [1 4]);
    inputTransport.Layout.Row = 4;
    inputTransport.ColumnWidth = {100, 120, 100, '1x'};

    inputPlayButton = uibutton(inputTransport, 'push', ...
        'Text', 'Play', ...
        'Enable', 'off', ...
        'ButtonPushedFcn', @playInputAudio);

    inputPauseButton = uibutton(inputTransport, 'push', ...
        'Text', 'Pause', ...
        'Enable', 'off', ...
        'ButtonPushedFcn', @pauseInputAudio);

    inputStopButton = uibutton(inputTransport, 'push', ...
        'Text', 'Stop', ...
        'Enable', 'off', ...
        'ButtonPushedFcn', @stopInputAudio);

    inputTimeLabel = uilabel(inputTransport, ...
        'Text', '0.00 s / 0.00 s', ...
        'HorizontalAlignment', 'right');

    inputFileLabel = uilabel(inputGrid, ...
        'Text', 'Source: none', ...
        'HorizontalAlignment', 'left');
    inputFileLabel.Layout.Row = 5;

    %% Results tab
    resultsGrid = uigridlayout(resultsTab, [5 1]);
    resultsGrid.RowHeight = {100, '1x', 50, 110, 45};
    resultsGrid.Padding = [10 10 10 10];

    resultHeader = uigridlayout(resultsGrid, [1 3]);
    resultHeader.Layout.Row = 1;
    resultHeader.ColumnWidth = {'1x', 180, '1x'};

    uilabel(resultHeader, ...
        'Text', 'Predicted digit:', ...
        'HorizontalAlignment', 'right', ...
        'FontSize', 18);

    digitLabel = uilabel(resultHeader, ...
        'Text', '-', ...
        'HorizontalAlignment', 'center', ...
        'FontSize', 52, ...
        'FontWeight', 'bold');

    resultInfoLabel = uilabel(resultHeader, ...
        'Text', 'Analyze an audio recording first.', ...
        'HorizontalAlignment', 'left');

    resultAxes = uiaxes(resultsGrid);
    resultAxes.Layout.Row = 2;
    title(resultAxes, 'Detected speech segment');
    xlabel(resultAxes, 'Time (seconds)');
    ylabel(resultAxes, 'Amplitude');
    grid(resultAxes, 'on');

    resultTransport = uigridlayout(resultsGrid, [1 4]);
    resultTransport.Layout.Row = 3;
    resultTransport.ColumnWidth = {100, 120, 100, '1x'};

    resultPlayButton = uibutton(resultTransport, 'push', ...
        'Text', 'Play', ...
        'Enable', 'off', ...
        'ButtonPushedFcn', @playResultAudio);

    resultPauseButton = uibutton(resultTransport, 'push', ...
        'Text', 'Pause', ...
        'Enable', 'off', ...
        'ButtonPushedFcn', @pauseResultAudio);

    resultStopButton = uibutton(resultTransport, 'push', ...
        'Text', 'Stop', ...
        'Enable', 'off', ...
        'ButtonPushedFcn', @stopResultAudio);

    resultTimeLabel = uilabel(resultTransport, ...
        'Text', '0.00 s / 0.00 s', ...
        'HorizontalAlignment', 'right');

    distanceTable = uitable(resultsGrid, ...
        'ColumnName', {'Digit', 'Euclidean Distance'}, ...
        'ColumnEditable', [false false], ...
        'Data', cell(0, 2));
    distanceTable.Layout.Row = 4;

    resultButtons = uigridlayout(resultsGrid, [1 2]);
    resultButtons.Layout.Row = 5;
    resultButtons.ColumnWidth = {'1x', '1x'};

    backButton = uibutton(resultButtons, 'push', ...
        'Text', 'Back to Input', ...
        'ButtonPushedFcn', @(~, ~) selectInputTab());

    newFileButton = uibutton(resultButtons, 'push', ...
        'Text', 'Upload a New File', ...
        'ButtonPushedFcn', @uploadNewFile);

    %% Load the model at startup
    loadModelIfAvailable();

    %% Callback functions
    function loadModelIfAvailable()
        if isfile(modelFile)
            try
                model = Classification.loadModel(modelFile);
                statusLabel.Text = 'Model loaded. Import or record one spoken digit.';
            catch modelError
                model = [];
                statusLabel.Text = 'The model file could not be loaded.';
                uialert(fig, modelError.message, 'Model Error');
            end
        else
            model = [];
            statusLabel.Text = 'Run TrainClassifier.m first to create digitModel.mat.';
        end
    end

    function importAudio(~, ~)
        [fileName, folderName] = uigetfile( ...
            {'*.wav;*.mp3;*.m4a', 'Audio Files (*.wav, *.mp3, *.m4a)'}, ...
            'Choose a recording containing one spoken digit');

        if isequal(fileName, 0)
            statusLabel.Text = 'Audio import was canceled.';
            return;
        end

        fullName = fullfile(folderName, fileName);

        try
            [signal, sampleRate] = AudioIO.importAudioFile(fullName);
            setInputAudio(signal, sampleRate, fileName);
            statusLabel.Text = 'Audio file loaded. Press Analyze.';
        catch importError
            uialert(fig, importError.message, 'Import Error');
            statusLabel.Text = 'The selected audio file could not be loaded.';
        end
    end

   function recordDigit(~, ~)
    stopAllPlayback();
    setInputControlsEnabled(false);

    recordingStatusLabel.Text = 'Get ready...';
    statusLabel.Text = ...
        'Prepare to say one digit. Recording will last 2 seconds.';

    drawnow;

    try
        [signal, sampleRate] = AudioIO.recordLiveAudio( ...
            2, 8000, 16, 1, @updateRecordingDisplay);

        setInputAudio(signal, sampleRate, ...
            'Live microphone recording');

        recordingStatusLabel.Text = 'Recording complete';
        statusLabel.Text = ...
            'Recording completed. Press Analyze.';

    catch recordingError
        recordingStatusLabel.Text = 'Recording failed';

        uialert(fig, recordingError.message, ...
            'Recording Error');

        statusLabel.Text = ...
            'Recording failed. Check the microphone permission.';
    end

    setInputControlsEnabled(true);
   end


function updateRecordingDisplay(stage, value)
    switch stage
        case 'prepare'
            recordingStatusLabel.Text = 'Get ready...';
            statusLabel.Text = ...
                'Prepare to say one digit.';

        case 'countdown'
            recordingStatusLabel.Text = sprintf('%d', value);
            statusLabel.Text = sprintf( ...
                'Recording starts in %d...', value);

        case 'recording'
            recordingStatusLabel.Text = ...
                'RECORDING - SPEAK NOW';

            statusLabel.Text = sprintf( ...
                'Recording now for %.1f seconds...', value);

        case 'finished'
            recordingStatusLabel.Text = ...
                'Recording complete';

            statusLabel.Text = ...
                'Recording finished.';
    end

    drawnow;
end

    function analyzeAudio(~, ~)
        if isempty(rawSignal)
            uialert(fig, 'Import or record an audio signal first.', 'No Audio');
            return;
        end

        if isempty(model)
            loadModelIfAvailable();
            if isempty(model)
                uialert(fig, ...
                    ['digitModel.mat was not found. Run TrainClassifier.m ' ...
                     'before using Analyze.'], ...
                    'Model Not Found');
                return;
            end
        end

        stopAllPlayback();
        analyzeButton.Enable = 'off';
        statusLabel.Text = 'Analyzing the recording...';
        drawnow;

        try
            [speechStart, speechEnd] = detectSpeechRegion(rawSignal, rawFs);

            options.fsTarget = 8000;
            options.applyPreEmphasis = true;
            options.preEmphCoeff = 0.97;
            options.trimSilenceFlag = true;
            options.normalize = true;
            options.targetPeak = 0.95;

            [processedSignal, processedFs] = AudioPreprocessing.preprocess( ...
                rawSignal, rawFs, options);

            if isempty(processedSignal) || max(abs(processedSignal)) < eps
                error('No usable speech was detected in the recording.');
            end

            features = FFTFeatureExtraction.extract( ...
                processedSignal, processedFs, false);

            [predictedDigit, distances] = Classification.classify(features, model);

            digitLabel.Text = num2str(predictedDigit);
            resultInfoLabel.Text = sprintf( ...
                'Detected at %.2f-%.2f seconds', speechStart, speechEnd);

            plotWaveform(resultAxes, processedSignal, processedFs, ...
                sprintf('Processed speech - predicted digit %d', predictedDigit));

            totalResultTime = length(processedSignal) / processedFs;
            resultTimeLabel.Text = sprintf('0.00 s / %.2f s', totalResultTime);

            [sortedDistances, order] = sort(distances(:));
            orderedDigits = model.digits(order(:));
            orderedDigits = orderedDigits(:);
            distanceTable.Data = [num2cell(orderedDigits), num2cell(sortedDistances)];

            % Replot the original waveform and mark the detected speech region.
            plotWaveform(inputAxes, rawSignal, rawFs, loadedName);
            hold(inputAxes, 'on');
            xline(inputAxes, speechStart, '--', 'Speech start');
            xline(inputAxes, speechEnd, '--', 'Speech end');
            hold(inputAxes, 'off');

            resultPlayButton.Enable = 'on';
            resultPauseButton.Enable = 'on';
            resultStopButton.Enable = 'on';

            tabs.SelectedTab = resultsTab;
            statusLabel.Text = sprintf('Analysis completed. Predicted digit: %d.', ...
                predictedDigit);
        catch analysisError
            processedSignal = [];
            processedFs = [];
            uialert(fig, analysisError.message, 'Analysis Error');
            statusLabel.Text = 'Analysis failed.';
        end

        analyzeButton.Enable = 'on';
    end

    function clearAudio(~, ~)
        stopAllPlayback();

        rawSignal = [];
        rawFs = [];
        processedSignal = [];
        processedFs = [];
        loadedName = '';

        cla(inputAxes);
        title(inputAxes, 'No audio loaded');
        xlabel(inputAxes, 'Time (seconds)');
        ylabel(inputAxes, 'Amplitude');
        grid(inputAxes, 'on');

        cla(resultAxes);
        title(resultAxes, 'Detected speech segment');
        xlabel(resultAxes, 'Time (seconds)');
        ylabel(resultAxes, 'Amplitude');
        grid(resultAxes, 'on');

        digitLabel.Text = '-';
        resultInfoLabel.Text = 'Analyze an audio recording first.';
        inputFileLabel.Text = 'Source: none';
        recordingStatusLabel.Text = ...
            'Ready to record one spoken digit';
        inputTimeLabel.Text = '0.00 s / 0.00 s';
        resultTimeLabel.Text = '0.00 s / 0.00 s';
        distanceTable.Data = cell(0, 2);

        analyzeButton.Enable = 'off';
        inputPlayButton.Enable = 'off';
        inputPauseButton.Enable = 'off';
        inputStopButton.Enable = 'off';
        resultPlayButton.Enable = 'off';
        resultPauseButton.Enable = 'off';
        resultStopButton.Enable = 'off';

        tabs.SelectedTab = inputTab;
        statusLabel.Text = 'Input cleared. Import or record another digit.';
    end

    function setInputAudio(signal, sampleRate, sourceName)
        stopAllPlayback();

        rawSignal = double(signal(:));
        rawFs = sampleRate;
        processedSignal = [];
        processedFs = [];
        loadedName = sourceName;

        plotWaveform(inputAxes, rawSignal, rawFs, sourceName);

        duration = length(rawSignal) / rawFs;
        inputTimeLabel.Text = sprintf('0.00 s / %.2f s', duration);
        inputFileLabel.Text = ['Source: ' sourceName];

        analyzeButton.Enable = 'on';
        inputPlayButton.Enable = 'on';
        inputPauseButton.Enable = 'on';
        inputStopButton.Enable = 'on';

        digitLabel.Text = '-';
        resultInfoLabel.Text = 'Press Analyze to recognize the digit.';
        distanceTable.Data = cell(0, 2);
        resultPlayButton.Enable = 'off';
        resultPauseButton.Enable = 'off';
        resultStopButton.Enable = 'off';
    end

    function plotWaveform(targetAxes, signal, sampleRate, plotTitle)
        cla(targetAxes);
        time = (0:length(signal)-1) / sampleRate;
        plot(targetAxes, time, signal, 'LineWidth', 1);
        grid(targetAxes, 'on');
        xlabel(targetAxes, 'Time (seconds)');
        ylabel(targetAxes, 'Amplitude');
        title(targetAxes, plotTitle, 'Interpreter', 'none');
        xlim(targetAxes, [0 max(time(end), 0.01)]);
    end

    function [startTime, endTime] = detectSpeechRegion(signal, sampleRate)
        % Uses the same 20 ms frame-energy idea as AudioPreprocessing.
        signal = double(signal(:));
        signal = signal - mean(signal);

        frameLength = max(1, round(0.02 * sampleRate));
        numberOfFrames = max(1, ceil(length(signal) / frameLength));
        energies = zeros(numberOfFrames, 1);

        for frame = 1:numberOfFrames
            firstSample = (frame - 1) * frameLength + 1;
            lastSample = min(length(signal), frame * frameLength);
            energies(frame) = sum(signal(firstSample:lastSample).^2);
        end

        maximumEnergy = max(energies);
        if maximumEnergy < eps
            startTime = 0;
            endTime = length(signal) / sampleRate;
            return;
        end

        activeFrames = find(energies > 0.05 * maximumEnergy);
        if isempty(activeFrames)
            startTime = 0;
            endTime = length(signal) / sampleRate;
            return;
        end

        startSample = (activeFrames(1) - 1) * frameLength + 1;
        endSample = min(length(signal), activeFrames(end) * frameLength);

        startTime = (startSample - 1) / sampleRate;
        endTime = (endSample - 1) / sampleRate;
    end

    %% Input audio playback
    function playInputAudio(~, ~)
        if isempty(rawSignal)
            return;
        end
        stopPlayer(inputPlayer);
        inputPlayer = makePlayer(rawSignal, rawFs, inputTimeLabel, inputPauseButton);
        play(inputPlayer);
        inputPauseButton.Text = 'Pause';
    end

    function pauseInputAudio(~, ~)
        [inputPlayer, inputPauseButton] = togglePause(inputPlayer, inputPauseButton);
    end

    function stopInputAudio(~, ~)
        stopPlayer(inputPlayer);
        inputPauseButton.Text = 'Pause';
        if ~isempty(rawSignal)
            inputTimeLabel.Text = sprintf('0.00 s / %.2f s', ...
                length(rawSignal) / rawFs);
        end
    end

    %% Processed-result playback
    function playResultAudio(~, ~)
        if isempty(processedSignal)
            return;
        end
        stopPlayer(resultPlayer);
        resultPlayer = makePlayer( ...
            processedSignal, processedFs, resultTimeLabel, resultPauseButton);
        play(resultPlayer);
        resultPauseButton.Text = 'Pause';
    end

    function pauseResultAudio(~, ~)
        [resultPlayer, resultPauseButton] = togglePause( ...
            resultPlayer, resultPauseButton);
    end

    function stopResultAudio(~, ~)
        stopPlayer(resultPlayer);
        resultPauseButton.Text = 'Pause';
        if ~isempty(processedSignal)
            resultTimeLabel.Text = sprintf('0.00 s / %.2f s', ...
                length(processedSignal) / processedFs);
        end
    end

    function player = makePlayer(signal, sampleRate, timeLabel, pauseButton)
        player = audioplayer(signal, sampleRate);
        totalTime = length(signal) / sampleRate;

        set(player, ...
            'TimerPeriod', 0.05, ...
            'TimerFcn', @(source, ~) updatePlaybackTime( ...
                source, timeLabel, totalTime), ...
            'StopFcn', @(~, ~) playbackFinished( ...
                timeLabel, pauseButton, totalTime));
    end

    function updatePlaybackTime(source, timeLabel, totalTime)
        if ~isvalid(fig)
            return;
        end
        currentSample = max(1, get(source, 'CurrentSample'));
        currentTime = (currentSample - 1) / get(source, 'SampleRate');
        timeLabel.Text = sprintf('%.2f s / %.2f s', currentTime, totalTime);
    end

    function playbackFinished(timeLabel, pauseButton, totalTime)
        if ~isvalid(fig)
            return;
        end
        timeLabel.Text = sprintf('%.2f s / %.2f s', totalTime, totalTime);
        pauseButton.Text = 'Pause';
    end

    function [player, pauseButton] = togglePause(player, pauseButton)
        if isempty(player)
            return;
        end

        try
            if isplaying(player)
                pause(player);
                pauseButton.Text = 'Resume';
            else
                resume(player);
                pauseButton.Text = 'Pause';
            end
        catch
            pauseButton.Text = 'Pause';
        end
    end

    function stopPlayer(player)
        if isempty(player)
            return;
        end
        try
            stop(player);
        catch
            % Player may already be stopped or deleted.
        end
    end

    function stopAllPlayback()
        stopPlayer(inputPlayer);
        stopPlayer(resultPlayer);
        inputPauseButton.Text = 'Pause';
        resultPauseButton.Text = 'Pause';
    end

    function setInputControlsEnabled(enabled)
        if enabled
            state = 'on';
        else
            state = 'off';
        end

        importButton.Enable = state;
        recordButton.Enable = state;
        cancelButton.Enable = state;

        if enabled && ~isempty(rawSignal)
            analyzeButton.Enable = 'on';
        else
            analyzeButton.Enable = 'off';
        end
    end

    function selectInputTab()
        tabs.SelectedTab = inputTab;
    end

    function uploadNewFile(~, ~)
        tabs.SelectedTab = inputTab;
        importAudio([], []);
    end

    function closeApplication(~, ~)
        stopAllPlayback();
        delete(fig);
    end
end
