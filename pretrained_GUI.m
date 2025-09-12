function Pretrained_GUI(oxyHb_data, data_info, n_segments, parent_dir, default_HB_range)

    % =============== main window ===============
    fig = uifigure('Name', 'Pretrained Model Testing GUI', 'Position', [100, 50, 1400, 750]);
    main_layout = uigridlayout(fig, [1,2]);
    main_layout.ColumnWidth = {'1.3x', '3x'};
    main_layout.RowHeight = {'1x'};
    main_layout.Padding = [20 20 20 20];
    main_layout.ColumnSpacing = 15;
    main_layout.RowSpacing = 10;

    %% =========== left panel ==========
    left_panel = uipanel(main_layout);
    left_panel.Layout.Row = 1;
    left_panel.Layout.Column = 1;
    % left_panel.Title = 'Functions';
    left_layout = uigridlayout(left_panel, [8,1]);
    left_layout.RowHeight = {'4x', 15, '1x', 0, '0.5x', 0, '1x', 15, '1.5x'};
    left_layout.Padding = [20 20 20 20]; % left bottom right top

    % info area textarea
    info_area = uitextarea(left_layout, 'Editable', 'off', 'FontSize', 16, ...
        'Value', { ...
            'PRETRAINED MODEL TESTING GUI'; ...
            ''; ...
            'Step 1: Preprocess and Prepare Testing Dataset'; ...
            '   • Preprocess according the pipline shown in the main interface'; ...
            '   • Generate scalogram images for quality assessment'; ...
            '   • Skip if already prepared'; ...
            ''; ...
            'Step 2: Select Model and Start Testing'; ...
            '   • Choose pretrained model'; ...
            '   • If you trained your own model, put .mat file in the same folder as the model name and select it'; ...
            '   • Run testing and visualize the quality assessment results'; ...
            ''; ...
            'Step 3: Save Testing Results'; ...
            '   • Save the testing results for all subjects'; ...
            ''; ...
            'Please proceed with the appropriate step based on your current progress.' ...
        });
    info_area.Layout.Row = 1;
    info_area.Layout.Column = 1;

    % 1. prepare dataset button
    prepare_btn = uibutton(left_layout, 'Text', '1. Preprocess and Prepare Testing Dataset', ...
        'FontSize', 16, 'FontWeight', 'bold', 'Enable', 'on');
    prepare_btn.Layout.Row = 3;
    prepare_btn.Layout.Column = 1;
    prepare_btn.ButtonPushedFcn = @PrepareDataset;

    % 2. model selection label
    model_label = uilabel(left_layout, 'Text', '2. Select model and start testing', ...
        'FontSize', 16, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'center');
    model_label.Layout.Row = 5;
    model_label.Layout.Column = 1;

    % dropdown and button in same row
    model_row = uigridlayout(left_layout, [1, 2]);
    model_row.Layout.Row = 7;
    model_row.Layout.Column = 1;
    model_row.ColumnWidth = {'0.8x', '1.2x'};
    model_row.RowHeight = {'1x'};
    model_row.Padding = [0, 0, 0, 0];

    model_dropdown = uidropdown(model_row, 'Items', {'SqueezeNet', 'GoogLeNet', 'ResNet', 'EfficientNet'}, ...
        'FontSize', 16);
    model_dropdown.Layout.Row = 1;
    model_dropdown.Layout.Column = 1;

    test_btn = uibutton(model_row, 'Text', 'Start Testing', ...
        'FontSize', 16, 'FontWeight', 'bold', 'Enable', 'on');
    test_btn.Layout.Row = 1;
    test_btn.Layout.Column = 2;
    test_btn.ButtonPushedFcn = @StartTesting;

    % 3. save button
    save_btn = uibutton(left_layout, 'Text', '3. Save Testing Results', ...
        'FontSize', 16, 'FontWeight', 'bold', 'Enable', 'on');
    save_btn.Layout.Row = 9;
    save_btn.Layout.Column = 1;
    save_btn.Enable = 'off';
    save_btn.ButtonPushedFcn = @SaveResults;
    
    %% =============== right visualization area ===============
    right_panel = uipanel(main_layout);
    right_panel.Layout.Row = 1;
    right_panel.Layout.Column = 2;
    % right_panel.Title = 'Visualization';
    right_layout = uigridlayout(right_panel, [2,1]);
    right_layout.RowHeight = {60, '1x'};
    right_layout.RowSpacing = 10;
    right_layout.Padding = [5 7 20 20]; % left bottom right top

    % create blank area initially
    blank_label = uilabel(right_layout, 'Text', 'Quality assessment - Visualization area will appear after testing completion', ...
        'FontSize', 20, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'center');
    blank_label.Layout.Row = [1,2];
    blank_label.Layout.Column = 1;

    % store data to appdata
    setappdata(fig, 'oxyHb_data', oxyHb_data);
    setappdata(fig, 'data_info', data_info);
    setappdata(fig, 'n_segments', n_segments);
    setappdata(fig, 'parent_dir', parent_dir);
    
    % store visualization area references
    setappdata(fig, 'right_layout', right_layout);
    setappdata(fig, 'blank_label', blank_label);
    % store default HB range for callbacks
    setappdata(fig, 'default_HB_range', default_HB_range);
end

%% ========================= visualization area functions =========================

function CreateVisualizationArea(fig, n_channels, n_segments, oxyHb_data, predictedLabels, subjects, channels, segments)
    % get right layout and blank label
    right_layout = getappdata(fig, 'right_layout');
    blank_label = getappdata(fig, 'blank_label');
    
    % delete blank label
    delete(blank_label);
    
    % calc page info
    channels_per_page = 5;
    total_pages = ceil(n_channels / channels_per_page);
    
    % --------------------------- top control row ---------------------------
    control_row = uigridlayout(right_layout, [1,5]);
    control_row.Layout.Row = 1;
    control_row.Layout.Column = 1;
    control_row.ColumnWidth = {20, '1.2x', 0, '3.2x', 0, '1x', 5, '1x', 20};
    control_row.Padding = [0, 0, 0, 0]; % left bottom right top
    
    % subject selection
    sub_names = {};
    for i = 1:length(oxyHb_data)
        sub_names{i} = oxyHb_data{i}.folder_name;
    end
    sub_dropdown = uidropdown(control_row, 'Items', sub_names, 'FontSize', 17, 'Enable', 'on');
    sub_dropdown.Layout.Row = 1;
    sub_dropdown.Layout.Column = 2;
    sub_dropdown.ValueChangedFcn = @(src,event) UpdateVisualization(fig, src, event);
    
    % center label
    info_label = uilabel(control_row, 'Text', 'Quality assessment - Page 1/1 (Ch 1-5)', 'FontSize', 19, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
    info_label.Layout.Row = 1;
    info_label.Layout.Column = 4;
    
    % left/right page buttons
    prev_btn = uibutton(control_row, 'Text', char(8592), 'FontSize', 24, 'FontWeight', 'bold');
    prev_btn.Layout.Row = 1;
    prev_btn.Layout.Column = 6;
    prev_btn.ButtonPushedFcn = @(src,event) ChangePage(fig, -1);
    
    next_btn = uibutton(control_row, 'Text', char(8594), 'FontSize', 24, 'FontWeight', 'bold');
    next_btn.Layout.Row = 1;
    next_btn.Layout.Column = 8;
    next_btn.ButtonPushedFcn = @(src,event) ChangePage(fig, 1);

    % ----------------- bottom image area 5x3 -------------------------
    image_grid = uigridlayout(right_layout, [5,3]);
    image_grid.Layout.Row = 2;
    image_grid.Layout.Column = 1;
    image_grid.RowHeight = {'1x','1x','1x','1x','1x'};
    image_grid.ColumnWidth = {10, 100, 5, '1x', 5, 60, 10};
    image_grid.RowSpacing = 0;
    
    % 5 rows, each row 3 cols: label, axes, label
    ch_labels = cell(5,1);
    axes_array = cell(5,1);
    q_labels = cell(5,1);
    
    for i = 1:5
        % left label
        ch_labels{i} = uilabel(image_grid, 'Text', sprintf('Ch %d', i), 'FontSize', 16, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        ch_labels{i}.Layout.Row = i;
        ch_labels{i}.Layout.Column = 2;
        % center axes
        axes_array{i} = uiaxes(image_grid);
        axes_array{i}.Layout.Row = i;
        axes_array{i}.Layout.Column = 4;
        axes_array{i}.XTick = [];
        axes_array{i}.YTick = [];
        axes_array{i}.Box = 'on';
        % right label
        q_labels{i} = uilabel(image_grid, 'Text', '--- %', 'FontSize', 16, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        q_labels{i}.Layout.Row = i;
        q_labels{i}.Layout.Column = 6;
    end
    
    % store to appdata
    setappdata(fig, 'control_row', control_row);
    setappdata(fig, 'sub_dropdown', sub_dropdown);
    setappdata(fig, 'info_label', info_label);
    setappdata(fig, 'prev_btn', prev_btn);
    setappdata(fig, 'next_btn', next_btn);
    setappdata(fig, 'image_grid', image_grid);
    setappdata(fig, 'ch_labels', ch_labels);
    setappdata(fig, 'axes_array', axes_array);
    setappdata(fig, 'q_labels', q_labels);
    setappdata(fig, 'n_channels', n_channels);
    setappdata(fig, 'n_segments', n_segments);
    setappdata(fig, 'channels_per_page', channels_per_page);
    setappdata(fig, 'total_pages', total_pages);
    setappdata(fig, 'current_page', 1);
    setappdata(fig, 'predictedLabels', predictedLabels);
    setappdata(fig, 'subjects', subjects);
    setappdata(fig, 'channels', channels);
    setappdata(fig, 'segments', segments);
    
    % set keyboard callback
    set(fig, 'KeyPressFcn', @(src,event) HandleKeyPress(fig, event));
    
    % initialize display
    UpdateVisualization(fig, sub_dropdown, []);
end

function UpdateVisualization(fig, src, event)
    % get current selected subject
    oxyHb_data = getappdata(fig, 'oxyHb_data');
    % get folder name list
    folder_names = cell(length(oxyHb_data), 1);
    for i = 1:length(oxyHb_data)
        folder_names{i} = oxyHb_data{i}.folder_name;
    end
    current_sub = find(strcmp(folder_names, src.Value));
    current_subject_name = folder_names{current_sub};
    
    % get page info
    current_page = getappdata(fig, 'current_page');
    channels_per_page = getappdata(fig, 'channels_per_page');
    n_channels = getappdata(fig, 'n_channels');
    
    % get actual segment count from predictions
    predictedLabels = getappdata(fig, 'predictedLabels');
    subjects = getappdata(fig, 'subjects');
    channels = getappdata(fig, 'channels');
    segments = getappdata(fig, 'segments');
    
    % calc actual segment count
    n_segments = max(segments);
    
    % get UI components
    info_label = getappdata(fig, 'info_label');
    ch_labels = getappdata(fig, 'ch_labels');
    axes_array = getappdata(fig, 'axes_array');
    q_labels = getappdata(fig, 'q_labels');
    
    % update title
    start_ch = (current_page - 1) * channels_per_page + 1;
    end_ch = min(current_page * channels_per_page, n_channels);
    info_label.Text = sprintf('Quality assessment - Page %d/%d (Ch %d-%d)', current_page, ceil(n_channels/channels_per_page), start_ch, end_ch);
    
    % get oxyHb data
    data = oxyHb_data{current_sub};
    oxyHb = data.oxyHb;
    Sch = data.Sch; % get current subject Sch
    
    % update each row
    for i = 1:5
        ch_idx = (current_page - 1) * channels_per_page + i;
        
        if ch_idx <= n_channels
            % show channel name (with long/short tag)
            if ismember(ch_idx, Sch)
                ch_labels{i}.Text = sprintf('Ch %d (short)', ch_idx);
            else
                ch_labels{i}.Text = sprintf('Ch %d (long)', ch_idx);
            end
            ch_labels{i}.Visible = 'on';
            
            % calc channel quality percent for current subject
            ch_sub_indices = find(strcmp(subjects, current_subject_name) & channels == ch_idx);
            ch_sub_predictions = predictedLabels(ch_sub_indices);
            good_count = sum(ch_sub_predictions == 'good');
            total_count = length(ch_sub_predictions);
            quality_percent = (good_count / total_count) * 100;
            q_labels{i}.Text = sprintf('%.1f%%', quality_percent);
            q_labels{i}.Visible = 'on';
            
            % plot oxyHb data
            ax = axes_array{i};
            ax.Visible = 'on';  % ensure axes visible
            cla(ax);
            
            % get full data for this channel
            ch_data = oxyHb(:, ch_idx);
            % use original time axis
            t = data.t;
            
            % draw background segments first
            hold(ax, 'on');
            data_length = length(ch_data);
            segment_length = ceil(data_length / n_segments);
            
            % get data y range for background area
            data_min = min(ch_data);
            data_max = max(ch_data);
            data_range = data_max - data_min;
            if data_range == 0
                data_range = 1; % avoid div by zero
            end
            y_margin = 0.1 * data_range;
            bg_y_min = data_min - y_margin;
            bg_y_max = data_max + y_margin;
            
            for seg = 1:n_segments
                start_idx = (seg-1)*segment_length+1;
                end_idx = min(seg*segment_length, data_length);
                
                % find prediction for this segment
                seg_indices = find(strcmp(subjects, current_subject_name) & channels == ch_idx & segments == seg);
                if ~isempty(seg_indices)
                    seg_prediction = predictedLabels(seg_indices(1));
                    
                    % convert categorical to string for comparison
                    seg_prediction_str = char(seg_prediction);
                    
                    % set background color
                    if strcmp(seg_prediction_str, 'good')
                        bg_color = [0.8, 1, 0.8]; % light green
                    else
                        bg_color = [1, 0.8, 0.8]; % light red
                    end
                    
                    % use fill to draw background rectangle
                    t_start = t(start_idx);
                    t_end = t(end_idx);
                    fill(ax, [t_start, t_end, t_end, t_start], [bg_y_min, bg_y_min, bg_y_max, bg_y_max], ...
                        bg_color, 'FaceAlpha', 0.3, 'EdgeColor', 'none');
                end
            end
            
            % then draw data curve
            plot(ax, t, ch_data, 'Color', [0.2, 0.6, 1], 'LineWidth', 2);
            xlim(ax, [t(1), t(end)]);
            % set y axis range
            ylim(ax, [bg_y_min, bg_y_max]);
            
            hold(ax, 'off');
            
            xlabel(ax, 'Time (s)');
            ylabel(ax, 'OxyHb');
            grid(ax, 'on');
            
            % set ticks and grid
            ax.XTickMode = 'auto';
            ax.YTickMode = 'auto';
            ax.GridAlpha = 0.3;
            ax.MinorGridAlpha = 0.1;
            
        else
            % hide extra components
            ch_labels{i}.Visible = 'off';
            q_labels{i}.Visible = 'off';
            cla(axes_array{i});
            axes_array{i}.Visible = 'off';  % hide axes itself
        end
    end
end

function ChangePage(fig, direction)
    current_page = getappdata(fig, 'current_page');
    total_pages = getappdata(fig, 'total_pages');
    
    new_page = current_page + direction;
    if new_page >= 1 && new_page <= total_pages
        setappdata(fig, 'current_page', new_page);
        sub_dropdown = getappdata(fig, 'sub_dropdown');
        UpdateVisualization(fig, sub_dropdown, []);
    end
end

function HandleKeyPress(fig, event)
    switch event.Key
        case 'leftarrow'
            ChangePage(fig, -1);
        case 'rightarrow'
            ChangePage(fig, 1);
    end
end

%% ========================= callback functions =========================

function PrepareDataset(src,~)
    fig = ancestor(src, 'figure');
    info_area = findobj(fig, 'Type', 'uitextarea');
    
    % disable warnings during fitting
    warning_state = warning('off', 'curvefit:fit:convergenceCriteriaMet');
    
    try
        % get data
        oxyHb_data = getappdata(fig, 'oxyHb_data');
        data_info = getappdata(fig, 'data_info');
        n_segments = getappdata(fig, 'n_segments');
        parent_dir = getappdata(fig, 'parent_dir');
        n_subs = length(oxyHb_data);
        n_channels = size(oxyHb_data{1}.oxyHb,2);
        total_samples = n_subs * n_channels * n_segments;
        estimated_time = total_samples * 0.45; %0.45s/sample
        info_area.Value = {sprintf('Preparing dataset...\n'); ...
                           sprintf('Subjects: %d , Channels: %d, Segments: %d\nTotal samples: %d\n\n', n_subs, n_channels, n_segments, total_samples); ...
                           sprintf('Please wait...（estimated time: %d min %d sec）\n', floor(estimated_time/60), floor(mod(estimated_time, 60)))};
        drawnow;
        
        % actual time
        t_start = tic;

        % create output dir
        Test_Dataset_dir = fullfile(parent_dir, 'Test_Dataset');
        if exist(Test_Dataset_dir, 'dir')
            % remove dir from path first to avoid warnings
            rmpath(Test_Dataset_dir);
            rmdir(Test_Dataset_dir, 's');
        end
        mkdir(Test_Dataset_dir);
        
        % calculate standardization images for each subject (for each segment)
        images_std = zeros(n_subs, n_channels, n_segments, 224, 224, 3, 'single');
        for i = 1:n_subs
            data = oxyHb_data{i};
            oxyHb = data.oxyHb;
            spectrum_HB = [];
            folder_name = data.folder_name;
            info_area.Value = [info_area.Value; {sprintf('  [%d/%d] %s processing...', i, n_subs, folder_name)}];
            drawnow;
            info_area.Value = info_area.Value;
            % ========== calc spectrum_HB for each subject ==========
            SamplingRate = data_info.sampling_rate;
            all_ch = 1:n_channels;
            d = data.d;
            t = data.t;
            s = data.s;
            SD = data.SD;
            Sch = data.Sch;
            d(isnan(d))=0;
            rawDataStruct.d = d;
            rawDataStruct.t = t;
            rawDataStruct.s = s;
            rawDataStruct.SD = SD;
            bpFmin = 0.5; bpFmax = 3;
            windowSec = 5;
            windowOverlap = 0;
            psp_threshold_fit = 0.1;
            sci_threshold_fit = 0.8;
            quality_threshold_fit = 0.9;
            
            while quality_threshold_fit >= 0.6
                qualityMatrics_fit = qtnirs(rawDataStruct,...
                    'freqCut',[bpFmin, bpFmax],...
                    'window',windowSec,...
                    'overlap',windowOverlap,...
                    'qualityThreshold',quality_threshold_fit,...
                    'sciThreshold', sci_threshold_fit,...
                    'pspThreshold', psp_threshold_fit,...
                    'conditionsMask','resting',...
                    'dodFlag',0,...
                    'guiFlag',0);
                badCh_indices = qualityMatrics_fit.bad_links;

                badCh_indices = badCh_indices(badCh_indices <= n_channels);
                goodCh_indices = true(1, n_channels); 
                goodCh_indices(badCh_indices) = false;
                good_ch = all_ch(goodCh_indices == 1);
                good_ch = setdiff(good_ch, Sch);

                if ~isempty(good_ch)
                    break;
                end
                quality_threshold_fit = quality_threshold_fit - 0.05;
            end
            
            % check after loop, if still no good_ch found, lower psp/sci thresholds and try again
            if isempty(good_ch)
                info_area.Value = [info_area.Value; {sprintf('    No best channels found with threshold 0.6, trying lower psp/sci thresholds...')};];
                drawnow;
                info_area.Value = info_area.Value;
                
                % lower psp/sci thresholds and try again
                psp_threshold_fit = 0.06;  % from 0.1 to 0.06
                sci_threshold_fit = 0.6;   % from 0.8 to 0.6
                quality_threshold_fit = 0.6;  % reset quality threshold
                
                qualityMatrics_fit = qtnirs(rawDataStruct,...
                    'freqCut',[bpFmin, bpFmax],...
                    'window',windowSec,...
                    'overlap',windowOverlap,...
                    'qualityThreshold',quality_threshold_fit,...
                    'sciThreshold', sci_threshold_fit,...
                    'pspThreshold', psp_threshold_fit,...
                    'conditionsMask','resting',...
                    'dodFlag',0,...
                    'guiFlag',0);
                badCh_indices = qualityMatrics_fit.bad_links;

                badCh_indices = badCh_indices(badCh_indices <= n_channels);
                goodCh_indices = true(1, n_channels); 
                goodCh_indices(badCh_indices) = false;
                good_ch = all_ch(goodCh_indices == 1);
                good_ch = setdiff(good_ch, Sch);
                
                % if still not found, use default range
                if isempty(good_ch)
                    default_HB_range = getappdata(fig, 'default_HB_range');
                    info_area.Value = [info_area.Value; {sprintf('    Still no best channels found even with lower thresholds, using default heartbeat range %.2f-%.2f Hz', default_HB_range(1), default_HB_range(2))}];
                    drawnow;
                    info_area.Value = info_area.Value;
                    % use default HB range, skip fitHeartbeatSpectrum
                    spectrum_HB = default_HB_range;
                else
                    info_area.Value = [info_area.Value; {sprintf('    Found %d best channels with lower thresholds.', length(good_ch))}];
                    drawnow;
                    info_area.Value = info_area.Value;
                end
            end
            
            % info_area.Value = [info_area.Value; {sprintf('    [debug] psp=%.2f, sci=%.2f, quality=%.2f, good_ch=%s', psp_threshold_fit, sci_threshold_fit, quality_threshold_fit, mat2str(good_ch))}];
            % drawnow;
            % info_area.Value = info_area.Value;

            % data cleanup: ensure no NaN in oxyHb
            oxyHb(isnan(oxyHb)) = 0;  % replace NaN with 0
            oxyHb(isinf(oxyHb)) = 0;  % replace Inf with 0

            % only call fitHeartbeatSpectrum when good channels found
            if ~isempty(good_ch)
                % call fitHeartbeatSpectrum
                BW_method = 'FW10M';
                Heartbeat_peaks_results = fitHeartbeatSpectrum(oxyHb, SamplingRate, good_ch, false, BW_method, 'off', folder_name);
                
                % check if heartbeat peaks found successfully
                if ~isempty(Heartbeat_peaks_results)
                    CF_values = [Heartbeat_peaks_results.CF];
                    BW_values = [Heartbeat_peaks_results.BW_FW10M];
                    CF_median = median(CF_values);
                    BW_median = median(BW_values);
                    HB_upper = CF_median + BW_median/2;
                    HB_lower = CF_median - BW_median/2;
                    spectrum_HB = [HB_lower, HB_upper];
                    
                    % show heartbeat range for this subject
                    info_area.Value = [info_area.Value; {sprintf('    Heartbeat range: %.2f-%.2f Hz', HB_lower, HB_upper)}];
                else
                    % if fitHeartbeatSpectrum fails, use default range
                    default_HB_range = getappdata(fig, 'default_HB_range');
                    info_area.Value = [info_area.Value; {sprintf('    Warning: fitHeartbeatSpectrum failed, using default range %.2f-%.2f Hz', default_HB_range(1), default_HB_range(2))}];
                    spectrum_HB = default_HB_range;
                end
            else
                % if no good channels found earlier, spectrum_HB already set to default above
                default_HB_range = getappdata(fig, 'default_HB_range');
                info_area.Value = [info_area.Value; {sprintf('    Using default heartbeat range: %.2f-%.2f Hz', default_HB_range(1), default_HB_range(2))}];
            end
            drawnow;
            info_area.Value = info_area.Value;

            HB_lower = spectrum_HB(1); HB_upper = spectrum_HB(2);
            for ch = 1:n_channels
                for seg = 1:n_segments
                    % segment
                    data_length = size(oxyHb,1);
                    segment_length = ceil(data_length / n_segments);
                    start_idx = (seg-1)*segment_length+1;
                    end_idx = min(seg*segment_length, data_length);
                    seg_data = oxyHb(start_idx:end_idx, ch);
                    if length(seg_data)<segment_length
                        seg_data = [seg_data; zeros(segment_length-length(seg_data),1)];
                    end
                    
                    % filtered cwt
                    sampling_rate = data_info.sampling_rate;
                    CF = mean(spectrum_HB); BW = diff(spectrum_HB);
                    bpFmin = CF - BW/2; bpFmax = CF + BW/2;
                    t = (0:length(seg_data)-1)/sampling_rate;
                    filtered_data = hmrBandpassFilt(seg_data, t, bpFmin, bpFmax);
                    fb = cwtfilterbank('SignalLength', length(filtered_data), 'SamplingFrequency', sampling_rate, 'VoicesPerOctave', 32);
                    [cfs, frq] = cwt(filtered_data, FilterBank = fb);
                    scalogram = abs(cfs);
                    % ========================== Standardization ==========================
                    % Define standard position parameters (same as main.m)
                    top_margin = 30; % Heartbeat band upper edge fixed at row 30
                    total_rows = 224; % Standard image height
                    
                    % Get heartbeat band boundaries for current subject
                    HB_upper = spectrum_HB(2);
                    HB_lower = spectrum_HB(1);
                    
                    % freq axis standardization
                    [~, idx_upper] = min(abs(frq - HB_upper)); % Upper index
                    [~, idx_lower] = min(abs(frq - HB_lower)); % Lower index
                    
                    % Calculate band height and padding
                    band_height = idx_lower - idx_upper + 1; % Band height (rows)
                    
                    % Calculate top padding
                    pad_top = top_margin - idx_upper;
                    
                    % Calculate bottom padding
                    pad_bottom = total_rows - (pad_top + size(scalogram, 1));
                    
                    % Add padding on frequency axis
                    % Top padding
                    if pad_top > 0
                        top_pad = zeros(pad_top, size(scalogram, 2));
                        scalogram_padded = [top_pad; scalogram];
                    else
                        % If pad_top is negative, crop top
                        crop_top = abs(pad_top);
                        scalogram_padded = scalogram(crop_top+1:end, :);
                        pad_top = 0; % Reset to 0 because it has been cropped
                    end
                    
                    % Bottom padding
                    if pad_bottom > 0
                        bottom_pad = zeros(pad_bottom, size(scalogram_padded, 2));
                        scalogram_padded = [scalogram_padded; bottom_pad];
                    else
                        % If pad_bottom is negative, crop bottom
                        crop_bottom = abs(pad_bottom);
                        scalogram_padded = scalogram_padded(1:end-crop_bottom, :);
                        pad_bottom = 0; % Reset to 0
                    end
                    
                    % Adjust image height to 224 rows
                    if size(scalogram_padded, 1) > total_rows
                        % If padded height exceeds 224, crop extra
                        scalogram_padded = scalogram_padded(1:total_rows, :);
                    elseif size(scalogram_padded, 1) < total_rows
                        % If padded height is less than 224, add bottom
                        add_bottom = total_rows - size(scalogram_padded, 1);
                        bottom_pad = zeros(add_bottom, size(scalogram_padded, 2));
                        scalogram_padded = [scalogram_padded; bottom_pad];
                        pad_bottom = pad_bottom + add_bottom; % Update bottom padding
                    end
                    
                    % Standardize time axis to 224 width
                    scalogram_std = imresize(scalogram_padded, [total_rows, total_rows], 'bilinear');
                    
                    % ------ For visualization: Scale using local max-min normalization ------
                    std_scaled = (scalogram_std - min(scalogram_std(:))) / (max(scalogram_std(:)) - min(scalogram_std(:))); % to [0, 1]     
                    std_index = round(std_scaled * 127) + 1; % to [1, 128]        
                    std_rgb = ind2rgb(std_index, jet(128));
                    % store to array
                    images_std(i, ch, seg, :, :, :) = permute(std_rgb, [1, 2, 3]);
                    % save image directly (merged loop)
                    img = squeeze(images_std(i, ch, seg, :, :, :));
                    filename = sprintf('%s_ch%02d_seg%02d.jpg', folder_name, ch, seg);
                    imwrite(img, fullfile(Test_Dataset_dir, filename));
                end
            end
        end
        
        % create imageDatastore (ref train_googlenet.m)
        imdsTest = imageDatastore(Test_Dataset_dir, 'FileExtensions', '.jpg');
        
        % save imageDatastore to appdata for testing
        setappdata(fig, 'imdsTest', imdsTest);
        
        % save to local
        save(fullfile(Test_Dataset_dir, 'imdsTest.mat'), 'imdsTest');

        % calc actual time
        t_end = toc(t_start);
        info_area.Value = [info_area.Value; {sprintf('\nImageDatastore created with %d images\n', numel(imdsTest.Files))}; ...
                           sprintf('Actual time: %d min %d sec\n', floor(t_end/60), floor(mod(t_end, 60))); ...
                           sprintf('=== Dataset prepared successfully! ===\n\n')];
        info_area.Value = [info_area.Value; {'Now you can select a model and start testing, or prepare dataset again if needed.'}];
        info_area.Value = info_area.Value;
    catch ME
        info_area.Value = [info_area.Value; {''}];
        info_area.Value = [info_area.Value; {'=========== ERROR ==========='}];
        info_area.Value = [info_area.Value; {sprintf('Dataset preparation failed: %s', ME.message)}];
        info_area.Value = [info_area.Value; {'Check command window for detailed error information.'}];
        info_area.Value = info_area.Value;
        
        fprintf('Error during PrepareDataset: %s\n', ME.message);
        fprintf('Error details: %s\n', getReport(ME, 'extended'));
    end
    
    % restore warning state
    warning(warning_state);
end

% ---------------------- get selected model info ----------------------
function [model_name, model_folder, model_var_name, model_mat_path] = GetSelectedModel(fig)
    % get current selected model
    model_dropdown = findobj(fig, 'Type', 'uidropdown');
    if isempty(model_dropdown)
        model_name = '';
        model_folder = '';
        model_var_name = '';
        model_mat_path = '';
        return;
    end
    
    model_name = model_dropdown.Value;
    
    % determine folder name and var name based on model name
    switch model_name
        case 'SqueezeNet'
            model_folder = 'SqueezeNet';
        case 'GoogLeNet'
            model_folder = 'GoogLeNet';
        case 'ResNet'
            model_folder = 'ResNet50';
        case 'EfficientNet'
            model_folder = 'EfficientNetB0';
    end
    
    parent_dir = getappdata(fig, 'parent_dir');
    model_root = fullfile(parent_dir, 'Pretrained Model', model_folder);
    
    % check if model folder exists
    if ~exist(model_root, 'dir')
        model_mat_path = '';
        model_var_name = '';
        return;
    end
    
    % let user select .mat file, can browse subfolders
    [file, path] = uigetfile('*.mat', sprintf('Select %s model file (can browse subfolders)', model_name), model_root);
    
    % refocus window to prevent minimization
    figure(fig);
    
    if isequal(file, 0)
        model_mat_path = '';
        model_var_name = '';
        return;
    end
    model_mat_path = fullfile(path, file);
    
    % detect model variable name in .mat file
    try
        mat_info = whos('-file', model_mat_path);
        var_names = {mat_info.name};
        
        % try several possible var name patterns
        possible_var_names = {
            ['trainedNet_', model_folder],  % our pretrained model format
            'trainedNet',                   % user saved model format
        };
        
        % find matching var name
        model_var_name = '';
        for i = 1:length(possible_var_names)
            if ismember(possible_var_names{i}, var_names)
                model_var_name = possible_var_names{i};
                break;
            end
        end
        
        % if no matching var name found, error
        if isempty(model_var_name)
            error('Cannot find valid model variable in the selected .mat file!\nExpected variable names: %s or %s\nFound variables: %s', ...
                  possible_var_names{1}, possible_var_names{2}, strjoin(var_names, ', '));
        end
        
    catch ME
        % if can't read file info, error
        error('Failed to read model file: %s\nError: %s', model_mat_path, ME.message);
    end
end

% ---------------------- start testing ----------------------
function StartTesting(src, ~)
    fig = ancestor(src, 'figure');
    info_area = findobj(fig, 'Type', 'uitextarea');
    
    % get data
    parent_dir = getappdata(fig, 'parent_dir');
    oxyHb_data = getappdata(fig, 'oxyHb_data');
    n_segments = getappdata(fig, 'n_segments');
    
    % check local saved imdsTest.mat file
    Test_Dataset_dir = fullfile(parent_dir, 'Data_image_for_testing');
    imdsTest_mat_path = fullfile(Test_Dataset_dir, 'imdsTest.mat');
    
    if exist(imdsTest_mat_path, 'file')
        % if local file exists, load it
        try
            load(imdsTest_mat_path, 'imdsTest');
            info_area.Value = {'Loading existing test dataset from local file...'};
            drawnow;
        catch ME
            info_area.Value = {'Error loading existing test dataset. Please prepare the testing dataset again.'};
            info_area.Value = [info_area.Value; {sprintf('Error: %s', ME.message)}];
            return;
        end
    else
        % if local file doesn't exist, check appdata
        if ~isappdata(fig, 'imdsTest')
            info_area.Value = {'Please prepare the testing dataset first!'};
            info_area.Value = [info_area.Value; {'Click "Prepare Testing Dataset" button to generate test images.'}];
            return;
        else
            imdsTest = getappdata(fig, 'imdsTest');
        end
    end
    
    n_subs = length(oxyHb_data);
    n_channels = size(oxyHb_data{1}.oxyHb, 2);
    
    try
        % get selected model info
        [model_name, model_folder, model_var_name, model_mat_path] = GetSelectedModel(fig);
        
        % check if model selected
        if isempty(model_name) || isempty(model_mat_path)
            info_area.Value = {'Please select a model first!'};
            return;
        end
        
        info_area.Value = {sprintf('Starting testing with %s...\n', model_name); ...
                           sprintf('Loading model from: %s\n\n', model_mat_path); ...
                           sprintf('Testing %d images...\n\n', numel(imdsTest.Files))};
        drawnow;
        info_area.Value = info_area.Value;
        % load model
        model_data = load(model_mat_path);
        trained_net = model_data.(model_var_name);
        
        info_area.Value = [info_area.Value; {'Model loaded successfully!'}];
        drawnow;
        info_area.Value = info_area.Value;
        % create augmentedImageDatastore for testing
        switch model_name
            case 'SqueezeNet'
                inputSize = [227 227 3];
            case {'GoogLeNet', 'ResNet', 'EfficientNet'}
                inputSize = [224 224 3];
        end
        
        augTest = augmentedImageDatastore(inputSize(1:2), imdsTest);
        
        % run prediction
        info_area.Value = [info_area.Value; {''}];
        info_area.Value = [info_area.Value; {'Running predictions...'}];
        drawnow;
        info_area.Value = info_area.Value;
        predictedLabels = classify(trained_net, augTest);
        
        % parse filenames to get subject, channel, segment info
        file_names = imdsTest.Files;
        n_files = numel(file_names);
        subjects = cell(n_files, 1); % 用cell存字符串
        channels = zeros(n_files, 1);
        segments = zeros(n_files, 1);
        for i = 1:n_files
            [~, filename] = fileparts(file_names{i});
            % filename format: <subject>_ch<channel>_seg<segment>
            pattern = '(.+)_ch(\d+)_seg(\d+)';
            tokens = regexp(filename, pattern, 'tokens');
            if ~isempty(tokens)
                subjects{i} = tokens{1}{1}; % 字符串
                channels(i) = str2double(tokens{1}{2});
                segments(i) = str2double(tokens{1}{3});
            else
                error('Cannot parse filename: %s', filename);
            end
        end
        
        % calc statistics
        % 1. count good/bad segments
        good_segments = sum(predictedLabels == 'good');
        bad_segments = sum(predictedLabels == 'bad');
        total_segments = numel(predictedLabels);
        good_seg_percent = (good_segments / total_segments) * 100;
        bad_seg_percent = (bad_segments / total_segments) * 100;
        
        % 2. count all good/all bad subject-channel combos
        total_subject_channels = n_subs * n_channels;
        subject_channel_results = zeros(total_subject_channels, 1); % 1=all good, 0=mixed, -1=all bad
        
        result_idx = 1;
        for sub = 1:n_subs
            for ch = 1:n_channels
                % find all segments for this subject-channel combo
                sub_ch_indices = find(strcmp(subjects, oxyHb_data{sub}.folder_name) & channels == ch);
                if ~isempty(sub_ch_indices)
                    sub_ch_predictions = predictedLabels(sub_ch_indices);
                    if all(sub_ch_predictions == 'good')
                        subject_channel_results(result_idx) = 1; % all good
                    elseif all(sub_ch_predictions == 'bad')
                        subject_channel_results(result_idx) = -1; % all bad
                    else
                        subject_channel_results(result_idx) = 0; % mixed
                    end
                end
                result_idx = result_idx + 1;
            end
        end
        
        all_good_channels = sum(subject_channel_results == 1);
        all_bad_channels = sum(subject_channel_results == -1);
        mixed_channels = sum(subject_channel_results == 0);
        total_channels_analyzed = total_subject_channels; % total analyzed subject-channel combos
        
        % 3. find channels bad for all subjects
        problematic_channels = [];
        for ch = 1:n_channels
            ch_all_subs_bad = true;
            for sub = 1:n_subs
                sub_ch_indices = find(strcmp(subjects, oxyHb_data{sub}.folder_name) & channels == ch);
                if ~isempty(sub_ch_indices)
                    sub_ch_predictions = predictedLabels(sub_ch_indices);
                    if any(sub_ch_predictions == 'good')
                        ch_all_subs_bad = false;
                        break;
                    end
                end
            end
            if ch_all_subs_bad
                problematic_channels = [problematic_channels; ch];
            end
        end
        
        % show results
        info_area.Value = {sprintf('=========== Testing Results ===========')};
        info_area.Value = [info_area.Value; {sprintf('%d Subjects x %d Channels x %d Segments = %d Images', n_subs, n_channels, n_segments, n_subs*n_channels*n_segments)}];
        info_area.Value = [info_area.Value; {''}];
        info_area.Value = [info_area.Value; {'Segment statistics (across all subjects and channels)'}];
        info_area.Value = [info_area.Value; {sprintf('High quality segments: %d/%d (%.1f%%)', good_segments, total_segments, good_seg_percent)}];
        info_area.Value = [info_area.Value; {sprintf('Low quality segments: %d/%d (%.1f%%)', bad_segments, total_segments, bad_seg_percent)}];
        info_area.Value = [info_area.Value; {''}];
        info_area.Value = [info_area.Value; {'Channel quality percentage'}];
        info_area.Value = [info_area.Value; {sprintf('All segments high quality (quality is 100%%): %d/%d (%.1f%%)', all_good_channels, total_channels_analyzed, all_good_channels/total_channels_analyzed*100)}];
        info_area.Value = [info_area.Value; {sprintf('All segments low quality (quality is 0%%): %d/%d (%.1f%%)', all_bad_channels, total_channels_analyzed, all_bad_channels/total_channels_analyzed*100)}];
        info_area.Value = [info_area.Value; {sprintf('Mixed quality (quality is between 0%% and 100%%): %d/%d (%.1f%%)', mixed_channels, total_channels_analyzed, mixed_channels/total_channels_analyzed*100)}];
        info_area.Value = [info_area.Value; {''}];
        info_area.Value = [info_area.Value; {'Now you can save the testing results for all subjects.'}];
        info_area.Value = info_area.Value;
        if ~isempty(problematic_channels)
            info_area.Value = [info_area.Value; {''}];
            info_area.Value = [info_area.Value; {'-------- Hardware issue warning --------'}];
            info_area.Value = [info_area.Value; {sprintf('Channels with all subjects bad: %s', num2str(problematic_channels'))}];
            info_area.Value = [info_area.Value; {'These channels may have hardware problems!'}];
            info_area.Value = [info_area.Value; {''}];
            info_area.Value = [info_area.Value; {'Now you can save the testing results for all subjects.'}];
            info_area.Value = info_area.Value;
            % analyze problematic channels source/detector
            try
                % try to get SD info from first subject data
                if isfield(oxyHb_data{1}, 'SD') && isfield(oxyHb_data{1}.SD, 'MeasList')
                    SD = oxyHb_data{1}.SD;
                    problematic_sources = [];
                    problematic_detectors = [];
                    
                    % get source/detector for problematic channels
                    for ch_idx = 1:length(problematic_channels)
                        ch = problematic_channels(ch_idx);
                        if ch <= size(SD.MeasList, 1)
                            source = SD.MeasList(ch, 1);
                            detector = SD.MeasList(ch, 2);
                            problematic_sources = [problematic_sources; source];
                            problematic_detectors = [problematic_detectors; detector];
                        end
                    end
                    
                    % check if sharing common source or detector
                    unique_sources = unique(problematic_sources);
                    unique_detectors = unique(problematic_detectors);
                    
                    if length(unique_sources) == 1
                        info_area.Value = [info_area.Value; {sprintf('(All of these channels share the same Source: %d)', unique_sources(1))}];
                        info_area.Value = info_area.Value;
                    elseif length(unique_detectors) == 1
                        info_area.Value = [info_area.Value; {sprintf('(All of these channels share the same Detector: %d)', unique_detectors(1))}];
                        info_area.Value = info_area.Value;
                    end
                end
            catch ME
                % if can't get SD info, ignore error and continue
                warning('Cannot analyze SD.MeasList information: %s', ME.message);
            end
        end
                
        % save results to appdata for visualization
        setappdata(fig, 'predictedLabels', predictedLabels);
        setappdata(fig, 'subjects', subjects);
        setappdata(fig, 'channels', channels);
        setappdata(fig, 'segments', segments);
        setappdata(fig, 'subject_channel_results', subject_channel_results);
        
        % create visualization area
        CreateVisualizationArea(fig, n_channels, n_segments, oxyHb_data, predictedLabels, subjects, channels, segments);
        
        % enable Save button
        save_btn = findobj(fig, 'Type', 'uibutton', 'Text', '3. Save Testing Results');
        if ~isempty(save_btn)
            save_btn.Enable = 'on';
        end
        
    catch ME
        info_area.Value = [info_area.Value; {''}];
        info_area.Value = [info_area.Value; {'=========== ERROR ==========='}];
        info_area.Value = [info_area.Value; {sprintf('Testing failed: %s', ME.message)}];
        info_area.Value = [info_area.Value; {'Check command window for detailed error information.'}];
        info_area.Value = info_area.Value;
        
        fprintf('Error during testing: %s\n', ME.message);
        fprintf('Error details: %s\n', getReport(ME, 'extended'));
    end
end

%% ========================= save results function =========================

    function SaveResults(src, ~)
        fig = ancestor(src, 'figure');
        info_area = findobj(fig, 'Type', 'uitextarea');
        
        % get data
        oxyHb_data = getappdata(fig, 'oxyHb_data');
        predictedLabels = getappdata(fig, 'predictedLabels');
        subjects = getappdata(fig, 'subjects');
        channels = getappdata(fig, 'channels');
        segments = getappdata(fig, 'segments');
        parent_dir = getappdata(fig, 'parent_dir');
        default_HB_range = getappdata(fig, 'default_HB_range');
        
        % timestamp for file name
        timestamp = datestr(now, 'yyyymmdd_HHMMSS');
    
    try
        % 1. prepare all sub's predicted quality labels
        info_area.Value = {sprintf('Saving testing results...')};
        info_area.Value = [info_area.Value; {sprintf('  Saving predicted labels...')}];
        drawnow;
        info_area.Value = info_area.Value;
        % create structure to store prediction results
        prediction_results = struct();
        n_subs = length(oxyHb_data);
        n_channels = size(oxyHb_data{1}.oxyHb, 2);
        n_segments = max(segments);
        
        for sub = 1:n_subs
            sub_name = oxyHb_data{sub}.folder_name;
            % create ch×seg array
            prediction_results.(sub_name) = cell(n_channels, n_segments);
            
            for ch = 1:n_channels
                for seg = 1:n_segments
                    % find corresponding prediction
                    seg_indices = find(strcmp(subjects, sub_name) & channels == ch & segments == seg);
                    if ~isempty(seg_indices)
                        prediction_results.(sub_name){ch, seg} = char(predictedLabels(seg_indices(1)));
                    else
                        prediction_results.(sub_name){ch, seg} = 'unknown';
                    end
                end
            end
        end
        
        % 2. prepare all sub's channel quality percentages
        info_area.Value = [info_area.Value; {sprintf('  Saving channel quality percentages...')}];
        drawnow;
        info_area.Value = info_area.Value;
        quality_percentages = struct();
        for sub = 1:n_subs
            sub_name = oxyHb_data{sub}.folder_name;
            % add prefix to avoid field name starting with a number
            quality_percentages.(sub_name) = zeros(n_channels, 1);
            
            for ch = 1:n_channels
                ch_indices = find(strcmp(subjects, sub_name) & channels == ch);
                ch_predictions = predictedLabels(ch_indices);
                good_count = sum(ch_predictions == 'good');
                total_count = length(ch_predictions);
                quality_percentages.(sub_name)(ch) = (good_count / total_count) * 100;
            end
        end
        
        % 3. prepare filtered data (bad segments set to null)
        info_area.Value = [info_area.Value; {sprintf('  Saving filtered data...')}];
        drawnow;
        info_area.Value = info_area.Value;
        filtered_data = struct();
        for sub = 1:n_subs
            sub_name = oxyHb_data{sub}.folder_name;
            original_data = oxyHb_data{sub};
                        
            % copy original data
            filtered_data.(sub_name) = original_data;
            
            % get subject's d and oxyHb data
            d_data = original_data.d;
            oxyHb_data_sub = original_data.oxyHb;
            
            % calculate segment length
            data_length = size(oxyHb_data_sub, 1);
            segment_length = ceil(data_length / n_segments);
            
            % mark bad segments positions
            bad_mask = false(size(oxyHb_data_sub));
            
            for ch = 1:n_channels
                for seg = 1:n_segments
                    start_idx = (seg-1)*segment_length+1;
                    end_idx = min(seg*segment_length, data_length);
                    
                    % find corresponding prediction
                    seg_indices = find(strcmp(subjects, sub_name) & channels == ch & segments == seg);
                    if ~isempty(seg_indices)
                        seg_prediction = char(predictedLabels(seg_indices(1)));
                        
                        % if bad segment, mark as true
                        if strcmp(seg_prediction, 'bad')
                            bad_mask(start_idx:end_idx, ch) = true;
                        end
                    end
                end
            end
            
            % set bad segments to NaN
            filtered_oxyHb = oxyHb_data_sub;
            filtered_oxyHb(bad_mask) = NaN;
            
            % for d data, need to handle corresponding channel count
            % assume d data column count is oxyHb's 2x (because d contains two wavelengths)
            if size(d_data, 2) == size(oxyHb_data_sub, 2) * 2
                filtered_d = d_data;
                for ch = 1:n_channels
                    ch_bad_mask = bad_mask(:, ch);
                    % set corresponding channel two wavelengths data to NaN
                    filtered_d(ch_bad_mask, ch*2-1:ch*2) = NaN;
                end
            else
                % if d data format different, directly copy
                filtered_d = d_data;
            end
            
            % save filtered data
            filtered_data.(sub_name).oxyHb = filtered_oxyHb;
            filtered_data.(sub_name).d = filtered_d;
        end
        
        % % 4. save each sub's all channels, each 5 channels per page, each page a big figure (5 rows 1 column), each sub a subfolder
        % info_area.Value = [info_area.Value; {sprintf('  Saving oxyHb plots (paged, 5 channels per figure)...')}];
        % drawnow;
        % info_area.Value = info_area.Value;
        % 
        % % create saving image folder
        % plots_dir = fullfile(parent_dir, 'Quality_assessment_plots');
        % if exist(plots_dir, 'dir')
        %     rmpath(plots_dir);
        %     rmdir(plots_dir, 's');
        % end
        % mkdir(plots_dir);
        % 
        % for sub = 1:n_subs
        %     sub_name = oxyHb_data{sub}.folder_name;
        %     raw_sub_name = sub_name;
        %     data = oxyHb_data{sub};
        %     oxyHb = data.oxyHb;
        %     t = data.t;
        %     sub_num_str = sprintf('Sub%02d', sub);
        %     subfolder = fullfile(plots_dir, sprintf('%s_%s', sub_num_str, raw_sub_name));
        %     if ~exist(subfolder, 'dir')
        %         mkdir(subfolder);
        %     end
        %     ch_per_fig = 5;
        %     n_ch = size(oxyHb,2);
        %     n_pages = ceil(n_ch/ch_per_fig);
        %     for page = 1:n_pages
        %         ch_start = (page-1)*ch_per_fig+1;
        %         ch_end = min(page*ch_per_fig, n_ch);
        %         fig_plot = figure('Visible', 'off', 'Position', [100 100 1200 300*ch_per_fig]);
        %         tl = tiledlayout(ch_per_fig,1,'TileSpacing','compact','Padding','compact');
        %         for i = 1:(ch_end-ch_start+1)
        %             ch = ch_start + i - 1;
        %             ax = nexttile(i);
        %             ch_data = oxyHb(:, ch);
        %             
        %             % first draw background segments
        %             hold on;
        %             data_length = size(oxyHb, 1);
        %             segment_length = ceil(data_length / n_segments);
        %             
        %             % get data y range to determine background area
        %             data_min = min(ch_data);
        %             data_max = max(ch_data);
        %             data_range = data_max - data_min;
        %             if data_range == 0
        %                 data_range = 1; % avoid div zero
        %             end
        %             y_margin = 0.1 * data_range;
        %             bg_y_min = data_min - y_margin;
        %             bg_y_max = data_max + y_margin;
        %             
        %             for seg = 1:n_segments
        %                 start_idx = (seg-1)*segment_length+1;
        %                 end_idx = min(seg*segment_length, data_length);
        %                 seg_indices = find(subjects == sub & channels == ch & segments == seg);
        %                 if ~isempty(seg_indices)
        %                     seg_prediction = predictedLabels(seg_indices(1));
        %                     seg_prediction_str = char(seg_prediction);
        %                     if strcmp(seg_prediction_str, 'good')
        %                         bg_color = [0.8, 1, 0.8];
        %                     else
        %                         bg_color = [1, 0.8, 0.8];
        %                     end
        %                     t_start = t(start_idx);
        %                     t_end = t(end_idx);
        %                     
        %                     % use fill to draw background rectangle
        %                     fill([t_start, t_end, t_end, t_start], [bg_y_min, bg_y_min, bg_y_max, bg_y_max], ...
        %                         bg_color, 'FaceAlpha', 0.3, 'EdgeColor', 'none');
        %                 end
        %             end
        %             
        %             % then draw data curve
        %             plot(t, ch_data, 'Color', [0.2, 0.6, 1], 'LineWidth', 2);
        %             
        %             % set y axis range
        %             ylim([bg_y_min, bg_y_max]);
        %             hold off;
        %             
        %             xlabel(ax, 'Time (s)');
        %             ylabel(ax, 'OxyHb');
        %             title(ax, sprintf('Ch %d', ch), 'Interpreter', 'none');
        %             grid(ax, 'on');
        %         end
        %         sgtitle(sprintf('%s - %s - Ch %02d-%02d', sub_num_str, raw_sub_name, ch_start, ch_end), 'FontSize', 18, 'Interpreter', 'none');
        %         plot_filename = fullfile(subfolder, sprintf('%s_%s_ch%02d-%02d_Quality_plot.png', sub_num_str, raw_sub_name, ch_start, ch_end));
        %         saveas(fig_plot, plot_filename);
        %         close(fig_plot);
        %     end
        % end
        % info_area.Value = [info_area.Value; {sprintf('  OxyHb plots saved to: %s', plots_dir)}];
        % drawnow;
        % info_area.Value = info_area.Value;
        
        save_file = fullfile(parent_dir, sprintf('quality_assessment_results_%s.mat', timestamp));
        save(save_file, 'prediction_results', 'quality_percentages', 'filtered_data');
        
        % show saving success info
        info_area.Value = [info_area.Value; {''}];
        info_area.Value = [info_area.Value; {sprintf('===== Save completed successfully! =====')}];
        info_area.Value = [info_area.Value; {sprintf('Saved file: %s', save_file)}];
        info_area.Value = [info_area.Value; {sprintf('Contains:')}];
        info_area.Value = [info_area.Value; {sprintf('1. prediction_results - All predicted quality labels')}];
        info_area.Value = [info_area.Value; {sprintf('2. quality_percentages - Channel quality percentages')}];
        info_area.Value = [info_area.Value; {sprintf('3. filtered_data - Data with bad segments set to NaN')}];
        info_area.Value = info_area.Value;
        
    catch ME
        info_area.Value = [info_area.Value; {''}];
        info_area.Value = [info_area.Value; {'=========== ERROR ==========='}];
        info_area.Value = [info_area.Value; {sprintf('Saving failed: %s', ME.message)}];
        info_area.Value = [info_area.Value; {'Check command window for detailed error information.'}];
        info_area.Value = info_area.Value;
        
        fprintf('Error during saving: %s\n', ME.message);
        fprintf('Error details: %s\n', getReport(ME, 'extended'));
    end
end