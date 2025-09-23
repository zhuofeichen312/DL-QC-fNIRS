function Training_GUI(oxyHb_data, data_info, n_segments, parent_dir, default_HB_range)
    % ============= main window =============
    fig = uifigure('Name', 'Training and Method Comparison GUI', 'Position', [50, 50, 1450, 750]);
    main_layout = uigridlayout(fig, [1,2]);
    main_layout.ColumnWidth = {'1.3x', '3.5x'};
    main_layout.RowHeight = {'1x'};
    main_layout.Padding = [20 20 20 20];
    main_layout.ColumnSpacing = 15;
    main_layout.RowSpacing = 10;

    %% ========== left panel ==========
    left_panel = uipanel(main_layout);
    left_panel.Layout.Row = 1;
    left_panel.Layout.Column = 1;
    left_layout = uigridlayout(left_panel, [9,1]);
    left_layout.RowHeight = {'3x', 0, '1x', 0, '1.5x', 0, 0, 0, '1x'};
    left_layout.Padding = [20 10 20 20]; % left bottom right top

    % info area
    info_area = uitextarea(left_layout, 'Editable', 'off', 'FontSize', 16, ...
        'Value', { ...
            'TRAINING & QUALITY ASSESSMENT GUI'; ...
            ''; ...
            'Step 1: Labeling'; ...
            '   • Label data with labeling tool for quality assessment'; ...
            '   • Skip if already labeled'; ...
            ''; ...
            'Step 2: Preprocess and Prepare Dataset'; ...
            '   • Preprocess according to pipeline in main interface'; ...
            '   • Create training, testing (10% of labeled data) datasets'; ...
            '   • Skip if already created'; ...
            ''; ...
            'Step 3: Training New Model'; ...
            '   • Select model architecture and train new model'; ...
            '   • Visualize training process and results, compare with other methods'; ...
            ''; ...
            'Step 4: Save Results'; ...
            '   • Save trained model and quality assessment results'; ...
            ''; ...
            'Proceed with appropriate step based on current progress.' ...
        });
    info_area.Layout.Row = 1;
    info_area.Layout.Column = 1;

    % labeling button -> open labeling popup window
    btn_labeling = uibutton(left_layout, 'Text', 'Labeling', 'FontSize', 16, 'FontWeight', 'bold');
    btn_labeling.Layout.Row = 3;
    btn_labeling.Layout.Column = 1;
    btn_labeling.ButtonPushedFcn = @(src,evt) open_labeling_popup();
   
    % model selection and training layout
    model_layout = uigridlayout(left_layout, [2,2]);
    model_layout.Layout.Row = 5;
    model_layout.Layout.Column = 1;
    model_layout.RowHeight = {'1x','1x'};
    model_layout.ColumnWidth = {'0.8x', '1.2x'};
    model_layout.Padding = [0, 5, 0, 5]; % left bottom right top

    % model dropdown and training button
    model_dropdown = uidropdown(model_layout, 'Items', {'SqueezeNet', 'GoogLeNet', 'ResNet', 'EfficientNet'}, 'FontSize', 15);
    model_dropdown.Layout.Row = 2;
    model_dropdown.Layout.Column = 1;

    btn_train_model = uibutton(model_layout, 'Text', 'Training New Model', 'FontSize', 16, 'FontWeight', 'bold');
    btn_train_model.Layout.Row = 2;
    btn_train_model.Layout.Column = 2;
    btn_train_model.ButtonPushedFcn = @(src,evt) train_new_model_callback();
    
    % preprocess dataset button
    btn_prepare_dataset = uibutton(model_layout, 'Text', 'Preprocess and Prepare Dataset', 'FontSize', 16, 'FontWeight', 'bold');
    btn_prepare_dataset.Layout.Row = 1;
    btn_prepare_dataset.Layout.Column = [1 2];
    btn_prepare_dataset.ButtonPushedFcn = @(src,evt) prepare_training_dataset_callback();

    % save results button
    btn_save_compare = uibutton(left_layout, 'Text', 'Save Method Comparison Results', 'FontSize', 16, 'FontWeight', 'bold');
    btn_save_compare.Layout.Row = 9;
    btn_save_compare.Layout.Column = 1;
    btn_save_compare.Enable = 'off';
    btn_save_compare.ButtonPushedFcn = @(src,evt) SaveResults();

    %% ========== right visualization area ==========
    right_panel = uipanel(main_layout);
    right_panel.Layout.Row = 1;
    right_panel.Layout.Column = 2;
    
    right_layout = uigridlayout(right_panel, [2,1]);
    right_layout.RowHeight = {40, '1x'};
    right_layout.RowSpacing = 5;
    right_layout.Padding = [5 7 20 20]; % left bottom right top

    % initialize visualization area: blank
    blank_label = uilabel(right_layout, 'Text', 'Quality assessment - Visualization area will appear after training completion', ...
        'FontSize', 20, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'center');
    blank_label.Layout.Row = [1,2];
    blank_label.Layout.Column = 1;
    
    % ========== visualization area variables initialization ==========
    % initialize
    default_HB_range = default_HB_range;
    trainedNet = [];
    trainedInfo = [];
    test_subjects = [];
    test_channels = [];
    test_segments = [];
    test_label_struct = struct();
    predicted_labels = [];
    true_labels = [];
    
    % visualization area variables
    test_sub_names = {};
    unique_test_subjects = [];
    n_channels = 0;
    channels_per_page = 5;
    total_pages = 1;
    vis_current_page = 1;
    cv_results = {};
    sci_results = {};
    
    % UI component refs
    vis_sub_dropdown = [];
    vis_info_label = [];
    vis_ch_labels = {};
    vis_axes_array = {};
    vis_q_labels = {};
    vis_cv_labels = {};
    vis_sci_labels = {};
    
    %% ========================= callback functions =========================
    function open_labeling_popup()
        % create popup window
        popup_fig = uifigure('Name', 'Labeling Tools', 'Position', [100, 100, 500, 400]);
        popup_layout = uigridlayout(popup_fig, [2,1]);
        popup_layout.RowHeight = {'3x', '1x'};
        popup_layout.Padding = [20 20 20 20];
        popup_layout.RowSpacing = 15;
        
        % top textarea
        popup_info_area = uitextarea(popup_layout, 'Editable', 'off', 'FontSize', 16, ...
            'Value', { ...
                'LABELING WORKFLOW'; ...
                ''; ...
                'Step 1: Prepare preprocessed images for labeling'; ...
                '   • First time? Click "Prepare Images"'; ...
                '   • Changed segments? Click "Prepare Images"'; ...
                ''; ...
                'Step 2: Label Data'; ...
                '   • Images ready? Click "Open Labeling Tool"'; ...
                '   • Continue labeling/checking existing labels? Click "Open Labeling Tool"'; ...
                ''; ...
                'Note: Prepare images only when needed.' ...
            });
        popup_info_area.Layout.Row = 1;
        popup_info_area.Layout.Column = 1;
        
        % bottom button area
        button_layout = uigridlayout(popup_layout, [1,2]);
        button_layout.Layout.Row = 2;
        button_layout.Layout.Column = 1;
        button_layout.ColumnWidth = {'1x', '1x'};
        button_layout.ColumnSpacing = 10;
        
        % prepare images button
        btn_prepare_img = uibutton(button_layout, 'Text', '1. Prepare Images', 'FontSize', 16, 'FontWeight', 'bold');
        btn_prepare_img.Layout.Row = 1;
        btn_prepare_img.Layout.Column = 1;
        btn_prepare_img.ButtonPushedFcn = @(src,evt) prepare_images_callback();
        
        % open labeling tool button
        btn_open_label = uibutton(button_layout, 'Text', '2. Open Labeling Tool', 'FontSize', 16, 'FontWeight', 'bold');
        btn_open_label.Layout.Row = 1;
        btn_open_label.Layout.Column = 2;
        btn_open_label.ButtonPushedFcn = @(src,evt) open_labeling_tool_callback();
        
        % ========== prepare images callback ==========
        function prepare_images_callback()
        % refocus window
        figure(popup_fig);
        
        warning_state = warning('off', 'curvefit:fit:convergenceCriteriaMet');
        output_root = fullfile(parent_dir, 'Data_image_for_labeling');

        % Only delete Sub_* folders, not labels.mat
        if exist(output_root, 'dir')
            subfolders_ = dir(fullfile(output_root, 'Sub_*'));
            for k = 1:length(subfolders_)
                subfolder_path = fullfile(output_root, subfolders_(k).name);
                if subfolders_(k).isdir
                    try
                        rmpath(subfolder_path);
                        rmdir(subfolder_path, 's');
                    catch
                        warning('Failed to remove subfolder: %s', subfolder_path);
                    end
                end
            end
        end
        mkdir(output_root);
        n_subs = length(oxyHb_data);
        progress_lines = {};
        n_channels = 0; n_segments_ = 0;
        if n_subs > 0
            n_channels = size(oxyHb_data{1}.oxyHb,2);
            n_segments_ = n_segments;
        end
        % estimate time
        total_images = n_subs * n_channels * n_segments_ * 2;
        avg_time_per_img = 0.5;
        est_time_sec = total_images * avg_time_per_img;
        est_time_sec_30 = round(est_time_sec/30)*30;
        est_min = floor(est_time_sec_30/60);
        est_sec = est_time_sec_30 - est_min*60;
        est_time_str = sprintf('Estimated time: %d min %d sec', est_min, est_sec);
        progress_lines{end+1} = 'Start saving Spectrum and CWT images...';
        progress_lines{end+1} = ['Save location: ', output_root];
        progress_lines{end+1} = '';
        progress_lines{end+1} = sprintf('Please wait... (Estimated time: %d min %d sec)', est_min, est_sec);
        progress_lines{end+1} = '';
        popup_info_area.Value = progress_lines;
        drawnow;
        t_start = tic;
        for i = 1:n_subs
            data = oxyHb_data{i};
            subname = data.folder_name;
            sub_dir = subname;
            sub_out_dir = fullfile(output_root, sub_dir);
            spectrum_dir = fullfile(sub_out_dir, 'Spectrum_image');
            cwt_dir = fullfile(sub_out_dir, 'CWT_image');
            progress_lines{end+1} = sprintf('[%d/%d] Processing Sub %s ...', i, n_subs, subname);
            popup_info_area.Value = progress_lines;
            drawnow;
            if ~exist(spectrum_dir,'dir'), mkdir(spectrum_dir); end
            if ~exist(cwt_dir,'dir'), mkdir(cwt_dir); end
            oxyHb = data.oxyHb;
            oxyHb(isnan(oxyHb)) = 0;
            oxyHb(isinf(oxyHb)) = 0;
            Sch = data.Sch;
            n_channels = size(oxyHb,2);
            n_segments_ = n_segments;
            [data_length, ~] = size(oxyHb);
            segment_length = ceil(data_length / n_segments_);
            SamplingRate = data_info.sampling_rate;
            all_ch = 1:n_channels;
            d = data.d;
            t = data.t;
            s = data.s;
            SD = data.SD;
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
                goodCh_indices = true(1, n_channels); 
                goodCh_indices(badCh_indices) = false;
                good_ch = all_ch(goodCh_indices == 1);
                good_ch = setdiff(good_ch, Sch);
                if ~isempty(good_ch)
                    break;
                end
                quality_threshold_fit = quality_threshold_fit - 0.05;
            end
            if isempty(good_ch)
                progress_lines{end+1} = sprintf('          No best channels found with threshold 0.6, trying lower psp/sci thresholds...');
                popup_info_area.Value = progress_lines;
                drawnow;
                psp_threshold_fit = 0.05;
                sci_threshold_fit = 0.5;
                quality_threshold_fit = 0.6;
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
                goodCh_indices = true(1, n_channels); 
                goodCh_indices(badCh_indices) = false;
                good_ch = all_ch(goodCh_indices == 1);
                good_ch = setdiff(good_ch, Sch);
                if isempty(good_ch)
                    progress_lines{end+1} = sprintf('          Still no best channels found even with lower thresholds, using default heartbeat range.');
                    popup_info_area.Value = progress_lines;
                    drawnow;
                    spectrum_HB = default_HB_range;
                else
                    progress_lines{end+1} = sprintf('          Found %d best channels with lower thresholds.', length(good_ch));
                    popup_info_area.Value = progress_lines;
                    drawnow;
                end
            end
            if ~isempty(good_ch)
                BW_method = 'FW10M';
                Heartbeat_peaks_results = fitHeartbeatSpectrum(oxyHb, SamplingRate, good_ch, false, BW_method, 'off', subname);
                if ~isempty(Heartbeat_peaks_results)
                    CF_values = [Heartbeat_peaks_results.CF];
                    BW_method_disp = 'FW10M';
                    BW_values = [Heartbeat_peaks_results.(['BW_' BW_method_disp])];
                    CF_median = median(CF_values);
                    BW_median = median(BW_values);
                    HB_upper = CF_median + BW_median/2;
                    HB_lower = CF_median - BW_median/2;
                    spectrum_HB = [HB_lower, HB_upper];
                else
                    progress_lines{end+1} = sprintf('          Warning: fitHeartbeatSpectrum failed, using default range 0.5-2.5 Hz');
                    popup_info_area.Value = progress_lines;
                    drawnow;
                    spectrum_HB = default_HB_range;
                end
            else
                progress_lines{end+1} = sprintf('          Using default heartbeat range: %.2f-%.2f Hz', spectrum_HB(1), spectrum_HB(2));
                popup_info_area.Value = progress_lines;
                drawnow;
            end
            for ch = 1:n_channels
                for seg = 1:n_segments_
                    start_idx = (seg-1)*segment_length+1;
                    end_idx = min(seg*segment_length, data_length);
                    seg_data = oxyHb(start_idx:end_idx, ch);
                    if length(seg_data)<segment_length
                        seg_data = [seg_data; zeros(segment_length-length(seg_data),1)];
                    end
                    [Pxx, f] = pwelch(seg_data, [], [], [], data_info.sampling_rate);
                    fig1 = figure('Visible','off');
                    plot(f, 10*log10(Pxx), 'Color', [217,83,25]/255, 'LineWidth', 1.5);
                    % x axis auto adapt frequency range
                    xlim([min(f), max(f)]);
                    hold on;
                    y_limits = ylim;
                    x_shade = linspace(spectrum_HB(1), spectrum_HB(2), 100);
                    y_shade = ones(size(x_shade)) * y_limits(2);
                    area(x_shade, y_shade, y_limits(1), 'FaceColor', [220,236,250]/255, 'FaceAlpha', 0.3, 'EdgeColor', 'none');
                    hold off;
                    title(sprintf('%s_Spectrum_Ch_%02d_Seg_%02d', subname, ch, seg),'Interpreter','none');
                    xlabel('Frequency (Hz)'); ylabel('Power (dB)'); grid on;
                    spectrum_img = fullfile(spectrum_dir, sprintf('%s_Spectrum_Ch_%02d_Seg_%02d.jpg', subname, ch, seg));
                    exportgraphics(fig1, spectrum_img, 'Resolution', 120);
                    close(fig1);
                    CF = mean(spectrum_HB); BW = diff(spectrum_HB);
                    bpFmin = CF - BW/2; bpFmax = CF + BW/2;
                    t = (0:length(seg_data)-1)/data_info.sampling_rate;
                    filtered_data = hmrBandpassFilt(seg_data, t, bpFmin, bpFmax);
                    fb = cwtfilterbank('SignalLength', length(filtered_data), 'SamplingFrequency', data_info.sampling_rate, 'VoicesPerOctave', 32);
                    [cfs, frq] = cwt(filtered_data, FilterBank = fb);
                    scalogram = abs(cfs);
                    fig2 = figure('Visible','off');
                    imagesc((1:size(scalogram,2))/data_info.sampling_rate, frq, scalogram);
                    colormap(jet);
                    set(gca,'YDir','normal');
                    axis off;
                    title(sprintf('%s_Original_CWT_Ch_%02d_Seg_%02d', subname, ch, seg),'Interpreter','none');
                    cwt_img = fullfile(cwt_dir, sprintf('%s_Original_CWT_Ch_%02d_Seg_%02d.jpg', subname, ch, seg));
                    exportgraphics(fig2, cwt_img, 'Resolution', 120);
                    close(fig2);
                end
            end
            progress_lines{end+1} = sprintf('  All spectrum images saved');
            popup_info_area.Value = progress_lines;
            drawnow;
            progress_lines{end+1} = sprintf('  All CWT images saved');
            popup_info_area.Value = progress_lines;
            drawnow;
        end
        popup_info_area.Value = {''};
        progress_lines = {};
        t_elapsed = toc(t_start);
        used_min = floor(t_elapsed/60);
        used_sec = round(mod(t_elapsed,60));
        used_time_str = sprintf('Actual time used: %d min %d sec', used_min, used_sec);
        progress_lines{end+1} = 'All done, can start labeling!';
        progress_lines{end+1} = used_time_str;
        popup_info_area.Value = progress_lines;
        warning(warning_state);
        end
        
        % ========== open labeling tool callback ==========
        function open_labeling_tool_callback()
            % refocus window
            figure(popup_fig);
            
            % Set Sch_global for labeling tool
            if ~isempty(oxyHb_data) && isfield(oxyHb_data{1}, 'Sch')
                Sch = oxyHb_data{1}.Sch;
            else
                Sch = [];
            end
            setappdata(0, 'Sch_global', Sch);
            label_gui_new();
            
            % close popup window
            close(popup_fig);
        end
    end

    function prepare_training_dataset_callback()
        training_dir = fullfile(parent_dir, 'Data_image_for_training');
        try
            labels_mat_path = fullfile(parent_dir, 'Data_image_for_labeling', 'labels.mat');
            if ~exist(labels_mat_path, 'file')
                info_area.Value = [info_area.Value; {'[Error] labels.mat not found!'}];
                return;
            end
            label_data = load(labels_mat_path);
            all_labels = label_data.all_labels;
            % save dir
            if exist(training_dir, 'dir')
                rmdir(training_dir, 's');
            end
            mkdir(training_dir);
            [trainImgs, valiImgs, testImgs] = prepare_dl_dataset_from_oxyHb(oxyHb_data, all_labels, info_area, training_dir, data_info);
            save(fullfile(training_dir, 'DL_dataset.mat'), 'trainImgs', 'valiImgs', 'testImgs');
        catch ME
            fprintf('\n=== DATASET PREPARATION ERROR ===\n');
            fprintf('Error: %s\n', ME.message);
            fprintf('File: %s\n', ME.stack(1).file);
            fprintf('Line: %d\n', ME.stack(1).line);
            fprintf('================================\n\n');
            
            info_area.Value = {'[Error] Dataset preparation failed. Check command window for details.'};
        end
    end

    function train_new_model_callback()
        training_dir = fullfile(parent_dir, 'Data_image_for_training');
        info_area.Value = {'========= Start Training ========='}; 
        drawnow;
        try
            dataset_mat_path = fullfile(training_dir, 'DL_dataset.mat');
            if exist(dataset_mat_path, 'file')
                load(dataset_mat_path, 'trainImgs', 'valiImgs', 'testImgs');
                info_area.Value = [info_area.Value; {sprintf('Loaded split dataset from %s', dataset_mat_path)}]; drawnow;
                info_area.Value = [info_area.Value; {sprintf('Total samples: %d (Train: %d, Vali: %d, Test: %d)', numel(trainImgs.Files)+numel(valiImgs.Files)+numel(testImgs.Files), numel(trainImgs.Files), numel(valiImgs.Files), numel(testImgs.Files))}]; drawnow;
                info_area.Value = [info_area.Value; {''}]; drawnow;
            else
                info_area.Value = [info_area.Value; {''; '[Error] DL_dataset.mat not found! Please prepare the dataset first.'}];
                return;
            end
            model_name = model_dropdown.Value;
            switch model_name
                case 'SqueezeNet'
                    [trainedNet, trainedInfo] = train_squeezenet_func(training_dir, info_area);
                case 'GoogLeNet'
                    [trainedNet, trainedInfo] = train_googlenet_func(training_dir, info_area);
                case 'ResNet'
                    [trainedNet, trainedInfo] = train_resnet50_func(training_dir, info_area);
                case 'EfficientNet'
                    [trainedNet, trainedInfo] = train_efficientnetb0_func(training_dir, info_area);
                otherwise
                    info_area.Value = [info_area.Value; '[Error] Unknown model selected!'];
                    trainedNet = [];
                    trainedInfo = struct();
            end
            
            % create visualization area after training
            if ~isempty(trainedNet)
                % extract test info from testImgs
                test_files = testImgs.Files;
                test_labels = testImgs.Labels;
                
                % reinitialize arrays
                test_subjects = [];
                test_channels = [];
                test_segments = [];
                true_labels = categorical();
                
                for i = 1:length(test_files)
                    [~, filename, ~] = fileparts(test_files{i});
                    % filename format: good_[folder_name]_ch1_seg1_[count] or bad_[folder_name]_ch1_seg1_[count]
                    pattern = '^(good|bad)_([^_]+(?:_[^_]+)*)_ch(\d+)_seg(\d+)_\d+';
                    tokens = regexp(filename, pattern, 'tokens');
                    if ~isempty(tokens)
                        label_str = tokens{1}{1}; % good or bad
                        folder_name = tokens{1}{2}; % subject folder name
                        ch_num = str2double(tokens{1}{3});
                        seg_num = str2double(tokens{1}{4});
                        
                        % find matching subject index
                        sub_idx = [];
                        for j = 1:length(oxyHb_data)
                            if strcmp(oxyHb_data{j}.folder_name, folder_name)
                                sub_idx = j;
                                break;
                            end
                        end
                        
                        if ~isempty(sub_idx)
                            test_subjects = [test_subjects; sub_idx];
                            test_channels = [test_channels; ch_num];
                            test_segments = [test_segments; seg_num];
                            true_labels = [true_labels; categorical({label_str})];
                        else
                            warning('Cannot find subject index for folder_name: %s', folder_name);
                        end
                    else
                        warning('Cannot parse filename: %s', filename);
                    end
                end
                
                % get predicted labels from training info
                predicted_labels = trainedInfo.predicted_labels;
                
                % create test label struct
                test_label_struct = struct('subjects', test_subjects, 'channels', test_channels, 'segments', test_segments);
                
                % update visualization area variables
                unique_test_subjects = unique(test_subjects);
                
                % create visualization area
                CreateTrainingVisualizationArea();
            end
            
        catch ME
            fprintf('\n=== TRAINING ERROR ===\n');
            fprintf('Error: %s\n', ME.message);
            fprintf('File: %s\n', ME.stack(1).file);
            fprintf('Line: %d\n', ME.stack(1).line);
            fprintf('=====================\n\n');
            
            if isrow(info_area.Value)
                info_area.Value = info_area.Value';
            end
            info_area.Value = [info_area.Value; {'[Error] Training failed. Check command window for details.'}];
        end
    end


    % ======================== data preparation function ========================
    function [trainImgs, valiImgs, testImgs] = prepare_dl_dataset_from_oxyHb(oxyHb_data, all_labels, info_area, training_dir, data_info)
        SamplingRate = data_info.sampling_rate;
        good_dir = fullfile(training_dir, 'good'); 
        bad_dir = fullfile(training_dir, 'bad'); 
        if ~exist(good_dir, 'dir'), mkdir(good_dir); end
        if ~exist(bad_dir, 'dir'), mkdir(bad_dir); end
        img_count = struct('good', 0, 'bad', 0);
        files = {}; labels = {}; subject_ids = {};
        n_subs = length(oxyHb_data);
        n_channels = size(oxyHb_data{1}.oxyHb,2);
        n_segments = size(all_labels.(oxyHb_data{1}.folder_name),2);
        total_samples = n_subs * n_channels * n_segments;
        estimated_time = total_samples * 0.2;
        info_area.Value = [{sprintf('=== Preparing deep learning dataset ===');
            sprintf('Subjects: %d, Channels: %d, Segments: %d, Total samples: %d', n_subs, n_channels, n_segments, total_samples);
            sprintf('Estimated time: %d min %d sec', floor(estimated_time/60), floor(mod(estimated_time,60)))}];
        drawnow;
        t_start = tic;
        for i = 1:n_subs
            data = oxyHb_data{i};
            oxyHb = data.oxyHb;
            folder_name = data.folder_name;
            info_area.Value = [info_area.Value; {sprintf('  [%d/%d] %s processing...', i, n_subs, folder_name)}];
            drawnow;
            info_area.Value = info_area.Value;
            n_channels = size(oxyHb,2);
            n_segments = size(all_labels.(oxyHb_data{1}.folder_name),2);
            if isfield(data, 'sampling_rate')
                SamplingRate = data.sampling_rate;
            elseif exist('data_info', 'var') && isfield(data_info, 'sampling_rate')
                SamplingRate = data_info.sampling_rate;
            else
                error('Cannot determine sampling rate for subject %s', folder_name);
            end
            Sch = data.Sch;
            d = data.d;
            t = data.t;
            s = data.s;
            SD = data.SD;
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
            all_ch = 1:n_channels;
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
                goodCh_indices = true(1, n_channels); 
                badCh_indices = badCh_indices(badCh_indices <= n_channels);
                goodCh_indices(badCh_indices) = false;
                good_ch = all_ch(goodCh_indices == 1);
                good_ch = setdiff(good_ch, Sch);
                if ~isempty(good_ch)
                    break;
                end
                quality_threshold_fit = quality_threshold_fit - 0.05;
            end
            if isempty(good_ch)
                psp_threshold_fit = 0.06;
                sci_threshold_fit = 0.6;
                quality_threshold_fit = 0.6;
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
            end
            % dynamic HB band
            BW_method = 'FW10M';
            Heartbeat_peaks_results = fitHeartbeatSpectrum(oxyHb, SamplingRate, good_ch, false, BW_method, 'off', folder_name);
            CF_values = [Heartbeat_peaks_results.CF];
            if strcmp(BW_method, 'all')
                BW_method_disp = 'FW10M';
            else
                BW_method_disp = BW_method;
            end
            BW_values = [Heartbeat_peaks_results.(['BW_' BW_method_disp])];
            CF_median = median(CF_values);
            BW_median = median(BW_values);
            HB_upper = CF_median + BW_median/2;
            HB_lower = CF_median - BW_median/2;
            info_area.Value = [info_area.Value; {sprintf('    Heartbeat range: %.2f-%.2f Hz', HB_lower, HB_upper)}];

            % segmentation
            data_length = size(oxyHb,1);
            segment_length = ceil(data_length / n_segments);
            for ch = 1:n_channels
                for seg = 1:n_segments
                    start_idx = (seg-1)*segment_length+1;
                    end_idx = min(seg*segment_length, data_length);
                    seg_data = oxyHb(start_idx:end_idx, ch);
                    if length(seg_data)<segment_length
                        seg_data = [seg_data; zeros(segment_length-length(seg_data),1)];
                    end
                    % filtered cwt
                    sampling_rate = SamplingRate;
                    CF = mean([HB_lower, HB_upper]); BW = diff([HB_lower, HB_upper]);
                    bpFmin = CF - BW/2; bpFmax = CF + BW/2;
                    t_seg = (0:length(seg_data)-1)/sampling_rate;
                    filtered_data = hmrBandpassFilt(seg_data, t_seg, bpFmin, bpFmax);
                    fb = cwtfilterbank('SignalLength', length(filtered_data), 'SamplingFrequency', sampling_rate, 'VoicesPerOctave', 32);
                    [cfs, frq] = cwt(filtered_data, FilterBank = fb);
                    scalogram = abs(cfs);
                    % normalize to 224x224
                    top_margin = 30; total_rows = 224;
                    [~, idx_upper] = min(abs(frq - HB_upper));
                    [~, idx_lower] = min(abs(frq - HB_lower));
                    pad_top = top_margin - idx_upper;
                    pad_bottom = total_rows - (pad_top + size(scalogram, 1));
                    if pad_top > 0
                        top_pad = zeros(pad_top, size(scalogram, 2));
                        scalogram_padded = [top_pad; scalogram];
                    else
                        crop_top = abs(pad_top);
                        scalogram_padded = scalogram(crop_top+1:end, :);
                        pad_top = 0;
                    end
                    if pad_bottom > 0
                        bottom_pad = zeros(pad_bottom, size(scalogram_padded, 2));
                        scalogram_padded = [scalogram_padded; bottom_pad];
                    else
                        crop_bottom = abs(pad_bottom);
                        scalogram_padded = scalogram_padded(1:end-crop_bottom, :);
                        pad_bottom = 0;
                    end
                    if size(scalogram_padded, 1) > total_rows
                        scalogram_padded = scalogram_padded(1:total_rows, :);
                    elseif size(scalogram_padded, 1) < total_rows
                        add_bottom = total_rows - size(scalogram_padded, 1);
                        bottom_pad = zeros(add_bottom, size(scalogram_padded, 2));
                        scalogram_padded = [scalogram_padded; bottom_pad];
                        pad_bottom = pad_bottom + add_bottom;
                    end
                    scalogram_std = imresize(scalogram_padded, [total_rows, total_rows], 'bilinear');
                    std_scaled = (scalogram_std - min(scalogram_std(:))) / (max(scalogram_std(:)) - min(scalogram_std(:)) + eps);
                    std_index = round(std_scaled * 127) + 1;
                    std_rgb = ind2rgb(std_index, jet(128));
                    % save by label
                    subject_field = folder_name;
                    if ~isfield(all_labels, subject_field)
                        warning('No labels found for subject %s, skipping.', folder_name);
                        continue;
                    end
                    label_mat = all_labels.(subject_field);
                    label = label_mat(ch, seg);
                    if label
                        target_folder = bad_dir;
                        img_count.bad = img_count.bad + 1;
                        count = img_count.bad;
                        label_str = 'bad';
                    else
                        target_folder = good_dir;
                        img_count.good = img_count.good + 1;
                        count = img_count.good;
                        label_str = 'good';
                    end
                    filename = sprintf('%s_%s_ch%d_seg%d_%d.jpg', label_str, folder_name, ch, seg, count);
                    imwrite(std_rgb, fullfile(target_folder, filename));
                    files{end+1,1} = fullfile(target_folder, filename);
                    labels{end+1,1} = label_str;
                    subject_ids{end+1,1} = folder_name;
                end
            end
        end
        imds = imageDatastore(training_dir, 'IncludeSubfolders', true, 'LabelSource', 'foldernames');
        n_good = img_count.good; n_bad = img_count.bad; total = n_good + n_bad;
        info_area.Value = [info_area.Value; {''}; {sprintf('------ Labeled samples ------')};
                            {sprintf('Total samples: %d', total)}; 
                            {sprintf('Good: %d (%.2f%%)', n_good, 100*n_good/total)}; 
                            {sprintf('Bad: %d (%.2f%%)', n_bad, 100*n_bad/total)}];
        drawnow;
        
        % ========== subject-wise split ======
        % extract subject id
        n = numel(imds.Files);
        subject_ids = cell(n,1);
        expr = '(good|bad)_(.+)_ch\d+_seg\d+_\d+';
        for i = 1:n
            [~, name, ~] = fileparts(imds.Files{i});
            tokens = regexp(name, expr, 'tokens');
            if ~isempty(tokens)
                subject_ids{i} = tokens{1}{2}; % subject id
            else
                error('Cannot extract subject id from %s', name);
            end
        end
        
        tbl = table(imds.Files, imds.Labels, subject_ids, 'VariableNames', {'Files','Labels','SubjectID'});
        subjects = unique(tbl.SubjectID);
        numSubjects = numel(subjects);
        rng(0); 
        subjects = subjects(randperm(numSubjects));
        num_train = round(0.8 * numSubjects);
        num_vali = round(0.1 * numSubjects);
        num_test = numSubjects - num_train - num_vali;
        train_subjects = subjects(1:num_train);
        vali_subjects = subjects(num_train+1:num_train+num_vali);
        test_subjects = subjects(num_train+num_vali+1:end);
        isTrain = ismember(tbl.SubjectID, train_subjects);
        isVali = ismember(tbl.SubjectID, vali_subjects);
        isTest = ismember(tbl.SubjectID, test_subjects);
        trainTbl = tbl(isTrain, :);
        valiTbl = tbl(isVali, :);
        testTbl = tbl(isTest, :);
        % balance train set good/bad only (undersample)
        good_idx = find(trainTbl.Labels == 'good');
        bad_idx = find(trainTbl.Labels == 'bad');
        n_min = min(numel(good_idx), numel(bad_idx));
        good_idx = good_idx(randperm(numel(good_idx), n_min));
        bad_idx = bad_idx(randperm(numel(bad_idx), n_min));
        balanced_idx = [good_idx; bad_idx];
        trainTbl = trainTbl(balanced_idx, :);
        trainImgs = imageDatastore(trainTbl.Files, 'Labels', trainTbl.Labels);
        valiImgs = imageDatastore(valiTbl.Files, 'Labels', valiTbl.Labels);
        testImgs = imageDatastore(testTbl.Files, 'Labels', testTbl.Labels);
        n_train = numel(trainImgs.Files);
        n_vali = numel(valiImgs.Files);
        n_test = numel(testImgs.Files);
        info_area.Value = [info_area.Value; {''}; {sprintf('------ Subject-wise split ------')};
            {sprintf('Train: %d (%.2f%%), Vali: %d (%.2f%%), Test: %d (%.2f%%)', n_train, 100*n_train/total, n_vali, 100*n_vali/total, n_test, 100*n_test/total)}];
        t_end = toc(t_start);
        info_area.Value = [info_area.Value; {sprintf('Actual time: %d min %d sec', floor(t_end/60), floor(mod(t_end,60)))}];
        info_area.Value = [info_area.Value; {''; 'DL dataset preparation complete, can select an architecture and start training!'}];
        drawnow;
    end

    % ======================== training function (SqueezeNet) ========================
    function [trainedNet, trainedInfo] = train_squeezenet_func(training_dir, info_area)
        info_area.Value = {'======= SqueezeNet Training ======='}; drawnow;
        % load pre-split dataset
        dataset_mat_path = fullfile(training_dir, 'DL_dataset.mat');
        if exist(dataset_mat_path, 'file')
            load(dataset_mat_path, 'trainImgs', 'valiImgs', 'testImgs');
        else
            error('DL_dataset.mat not found in %s', training_dir);
        end
        % network structure
        classNames = categories(trainImgs.Labels);
        numClasses = numel(classNames);
        
        % data augmentation
        imageAugmenter = imageDataAugmenter(...
            'RandXTranslation', [-10 10], ...
            'RandYTranslation', [-10 10], ...
            'RandScale', [0.9 1.1], ...
            'RandXShear', [-10 10], ...
            'RandYShear', [-10 10]);
        
        % data augmentation (train only) - SqueezeNet needs 227x227
        inputSize = [227 227 3];
        augTrain = augmentedImageDatastore(inputSize(1:2), trainImgs, 'DataAugmentation', imageAugmenter);
        augVali = augmentedImageDatastore(inputSize(1:2), valiImgs);
        augTest = augmentedImageDatastore(inputSize(1:2), testImgs);
        
        net = squeezenet;
        lgraph = layerGraph(net);
        newConvLayer = convolution2dLayer(1, numClasses, 'Name', 'new_conv10', ...
            'WeightLearnRateFactor', 20, 'BiasLearnRateFactor', 20);
        lgraph = replaceLayer(lgraph, 'conv10', newConvLayer);
        newClassLayer = classificationLayer('Name', 'new_classoutput');
        lgraph = replaceLayer(lgraph, 'ClassificationLayer_predictions', newClassLayer);
        options = trainingOptions('adam', ...
            'InitialLearnRate', 0.0001, ...
            'MaxEpochs', 50, ...
            'MiniBatchSize', 32, ...
            'Shuffle', 'every-epoch', ...
            'ValidationData', augVali, ...
            'ValidationFrequency', floor(numel(trainImgs.Files)/32), ...
            'ValidationPatience', 5, ...
            'L2Regularization', 1e-4, ...
            'Verbose', true, ...
            'Plots', 'none', ...
            'ExecutionEnvironment', 'auto');
        tic_train = tic;
        info_area.Value = [info_area.Value; 'Training SqueezeNet...']; drawnow;
        [trainedNet, info] = trainNetwork(augTrain, lgraph, options);
        train_time = toc(tic_train);
        info_area.Value = [info_area.Value; {''}]; drawnow;
        info_area.Value = [info_area.Value; sprintf('== Training complete (time: %.2f min) ==', train_time/60)]; drawnow;
        info_area.Value = [info_area.Value; sprintf('Best Val Accuracy = %.2f%%', max(info.ValidationAccuracy))]; drawnow;
        info_area.Value = [info_area.Value; sprintf('Final Train Accuracy = %.2f%%', info.TrainingAccuracy(end))]; drawnow;
        % test evaluation
        trueLabels = testImgs.Labels;
        predictedLabels = classify(trainedNet, augTest);
        cm = confusionmat(trueLabels, predictedLabels);
        classNames = categories(trueLabels);
        [accuracy, metrics_bad] = evaluate_model(predictedLabels, trueLabels, "bad");
        [~, metrics_good] = evaluate_model(predictedLabels, trueLabels, "good");

        info_area.Value = [info_area.Value;
            {''};
            {'----- Test results -----'};
            {sprintf('Test Accuracy: %.2f%%', accuracy*100)};
            {sprintf('Specificity (low): %.2f%%', metrics_bad.Specificity*100)};
            {sprintf('Precision (low): %.2f%%', metrics_bad.Precision*100)};
            {sprintf('Recall (low): %.2f%%', metrics_bad.Recall*100)};
            {sprintf('F1-Score (low): %.2f%%', metrics_bad.F1Score*100)};
            {sprintf('Specificity (high): %.2f%%', metrics_good.Specificity*100)};
            {sprintf('Precision (high): %.2f%%', metrics_good.Precision*100)};
            {sprintf('Recall (high): %.2f%%', metrics_good.Recall*100)};
            {sprintf('F1-Score (high): %.2f%%', metrics_good.F1Score*100)}];
        drawnow;
        trainedInfo = struct();
        trainedInfo.training_info = info;
        trainedInfo.confusion_matrix = cm;
        trainedInfo.test_accuracy = accuracy;
        trainedInfo.test_metrics_bad = metrics_bad;
        trainedInfo.test_metrics_good = metrics_good;
        trainedInfo.predicted_labels = predictedLabels;
        % package performance_metrics struct
        performance_metrics = struct();
        performance_metrics.confusion_matrix = cm;
        performance_metrics.test_accuracy = accuracy;
        performance_metrics.metrics_bad = metrics_bad;
        performance_metrics.metrics_good = metrics_good;
        performance_metrics.classNames = classNames;
        % save to global for save button
        last_performance_metrics = performance_metrics;
        % enable save button
        btn_save_compare.Enable = 'on';
    end

    % ======================== training function (GoogLeNet) ========================
    function [trainedNet, trainedInfo] = train_googlenet_func(training_dir, info_area)
        info_area.Value = {'======= GoogLeNet Training ======='}; drawnow;
        % load pre-split dataset
        dataset_mat_path = fullfile(training_dir, 'DL_dataset.mat');
        if exist(dataset_mat_path, 'file')
            load(dataset_mat_path, 'trainImgs', 'valiImgs', 'testImgs');
        else
            error('DL_dataset.mat not found in %s', training_dir);
        end
        classNames = categories(trainImgs.Labels);
        numClasses = numel(classNames);
        
        % data augmentation
        imageAugmenter = imageDataAugmenter(...
            'RandXTranslation', [-10 10], ...
            'RandYTranslation', [-10 10], ...
            'RandScale', [0.9 1.1], ...
            'RandXShear', [-10 10], ...
            'RandYShear', [-10 10]);
        
        % data augmentation (train only) - GoogLeNet needs 224x224
        inputSize = [224 224 3];
        augTrain = augmentedImageDatastore(inputSize(1:2), trainImgs, 'DataAugmentation', imageAugmenter);
        augVali = augmentedImageDatastore(inputSize(1:2), valiImgs);
        augTest = augmentedImageDatastore(inputSize(1:2), testImgs);
        
        net = googlenet;
        lgraph = layerGraph(net);
        newFCLayer = fullyConnectedLayer(numClasses, 'Name', 'new_fc', ...
            'WeightLearnRateFactor', 20, 'BiasLearnRateFactor', 20);
        lgraph = replaceLayer(lgraph, 'loss3-classifier', newFCLayer);
        newClassLayer = classificationLayer('Name', 'new_classoutput');
        lgraph = replaceLayer(lgraph, 'output', newClassLayer);
        options = trainingOptions('adam', ...
            'InitialLearnRate', 0.0001, ...
            'MaxEpochs', 50, ...
            'MiniBatchSize', 32, ...
            'Shuffle', 'every-epoch', ...
            'ValidationData', augVali, ...
            'ValidationFrequency', floor(numel(trainImgs.Files)/32), ...
            'ValidationPatience', 5, ...
            'L2Regularization', 1e-4, ...
            'LearnRateSchedule', 'piecewise', ...
            'LearnRateDropFactor', 0.1, ...
            'LearnRateDropPeriod', 10, ...
            'Verbose', true, ...
            'Plots', 'none', ...
            'ExecutionEnvironment', 'auto');
        tic_train = tic;
        info_area.Value = [info_area.Value; 'Training GoogLeNet...']; drawnow;
        [trainedNet, info] = trainNetwork(augTrain, lgraph, options);
        train_time = toc(tic_train);
        info_area.Value = [info_area.Value; {''}]; drawnow;
        info_area.Value = [info_area.Value; sprintf('== Training complete (time: %.2f min) ==', train_time/60)]; drawnow;
        info_area.Value = [info_area.Value; sprintf('Best Val Accuracy = %.2f%%', max(info.ValidationAccuracy))]; drawnow;
        info_area.Value = [info_area.Value; sprintf('Final Train Accuracy = %.2f%%', info.TrainingAccuracy(end))]; drawnow;
        trueLabels = testImgs.Labels;
        predictedLabels = classify(trainedNet, augTest);
        cm = confusionmat(trueLabels, predictedLabels);
        classNames = categories(trueLabels);
        [accuracy, metrics_bad] = evaluate_model(predictedLabels, trueLabels, "bad");
        [~, metrics_good] = evaluate_model(predictedLabels, trueLabels, "good");

        info_area.Value = [info_area.Value;
            {''};
            {'----- Test results -----'};
            {sprintf('Test Accuracy: %.2f%%', accuracy*100)};
            {sprintf('Specificity (low): %.2f%%', metrics_bad.Specificity*100)};
            {sprintf('Precision (low): %.2f%%', metrics_bad.Precision*100)};
            {sprintf('Recall (low): %.2f%%', metrics_bad.Recall*100)};
            {sprintf('F1-Score (low): %.2f%%', metrics_bad.F1Score*100)};
            {sprintf('Specificity (high): %.2f%%', metrics_good.Specificity*100)};
            {sprintf('Precision (high): %.2f%%', metrics_good.Precision*100)};
            {sprintf('Recall (high): %.2f%%', metrics_good.Recall*100)};
            {sprintf('F1-Score (high): %.2f%%', metrics_good.F1Score*100)}];
        drawnow;
        trainedInfo = struct();
        trainedInfo.training_info = info;
        trainedInfo.confusion_matrix = cm;
        trainedInfo.test_accuracy = accuracy;
        trainedInfo.test_metrics_bad = metrics_bad;
        trainedInfo.test_metrics_good = metrics_good;
        trainedInfo.predicted_labels = predictedLabels;
        % package performance_metrics struct
        performance_metrics = struct();
        performance_metrics.confusion_matrix = cm;
        performance_metrics.test_accuracy = accuracy;
        performance_metrics.metrics_bad = metrics_bad;
        performance_metrics.metrics_good = metrics_good;
        performance_metrics.classNames = classNames;
        % save to global for save button
        last_performance_metrics = performance_metrics;
        % enable save button
        btn_save_compare.Enable = 'on';
    end

    % ======================== training function (ResNet50) ========================
    function [trainedNet, trainedInfo] = train_resnet50_func(training_dir, info_area)
        info_area.Value = {'======= ResNet-50 Training ======='}; drawnow;
        % load pre-split dataset
        dataset_mat_path = fullfile(training_dir, 'DL_dataset.mat');
        if exist(dataset_mat_path, 'file')
            load(dataset_mat_path, 'trainImgs', 'valiImgs', 'testImgs');
        else
            error('DL_dataset.mat not found in %s', training_dir);
        end
        classNames = categories(trainImgs.Labels);
        numClasses = numel(classNames);
        
        % data augmentation
        imageAugmenter = imageDataAugmenter(...
            'RandXTranslation', [-10 10], ...
            'RandYTranslation', [-10 10], ...
            'RandScale', [0.9 1.1], ...
            'RandXShear', [-10 10], ...
            'RandYShear', [-10 10]);
        
        % data augmentation  (train only) - ResNet50 needs 224x224
        inputSize = [224 224 3];
        augTrain = augmentedImageDatastore(inputSize(1:2), trainImgs, 'DataAugmentation', imageAugmenter);
        augVali = augmentedImageDatastore(inputSize(1:2), valiImgs);
        augTest = augmentedImageDatastore(inputSize(1:2), testImgs);
        
        net = resnet50;
        lgraph = layerGraph(net);
        fcLayerName = 'fc1000';
        classLayerName = 'ClassificationLayer_fc1000';
        newFCLayer = fullyConnectedLayer(numClasses, 'Name', 'new_fc', ...
            'WeightLearnRateFactor', 20, 'BiasLearnRateFactor', 20);
        lgraph = replaceLayer(lgraph, fcLayerName, newFCLayer);
        newClassLayer = classificationLayer('Name', 'new_classoutput');
        lgraph = replaceLayer(lgraph, classLayerName, newClassLayer);
        options = trainingOptions('adam', ...
            'InitialLearnRate', 0.0001, ...
            'MaxEpochs', 50, ...
            'MiniBatchSize', 32, ...
            'Shuffle', 'every-epoch', ...
            'ValidationData', augVali, ...
            'ValidationFrequency', floor(numel(trainImgs.Files)/32), ...
            'ValidationPatience', 5, ...
            'L2Regularization', 1e-4, ...
            'LearnRateSchedule', 'piecewise', ...
            'LearnRateDropFactor', 0.1, ...
            'LearnRateDropPeriod', 10, ...
            'Verbose', true, ...
            'Plots', 'none', ...
            'ExecutionEnvironment', 'auto');
        tic_train = tic;
        info_area.Value = [info_area.Value; 'Training ResNet-50...']; drawnow;
        [trainedNet, info] = trainNetwork(augTrain, lgraph, options);
        train_time = toc(tic_train);
        info_area.Value = [info_area.Value; {''}]; drawnow;
        info_area.Value = [info_area.Value; sprintf('== Training complete (time: %.2f min) ==', train_time/60)]; drawnow;
        info_area.Value = [info_area.Value; sprintf('Best Val Accuracy = %.2f%%', max(info.ValidationAccuracy))]; drawnow;
        info_area.Value = [info_area.Value; sprintf('Final Train Accuracy = %.2f%%', info.TrainingAccuracy(end))]; drawnow;
        trueLabels = testImgs.Labels;
        predictedLabels = classify(trainedNet, augTest);
        cm = confusionmat(trueLabels, predictedLabels);
        classNames = categories(trueLabels);
        [accuracy, metrics_bad] = evaluate_model(predictedLabels, trueLabels, "bad");
        [~, metrics_good] = evaluate_model(predictedLabels, trueLabels, "good");

        info_area.Value = [info_area.Value;
            {''};
            {'----- Test results -----'};
            {sprintf('Test Accuracy: %.2f%%', accuracy*100)};
            {sprintf('Specificity (low): %.2f%%', metrics_bad.Specificity*100)};
            {sprintf('Precision (low): %.2f%%', metrics_bad.Precision*100)};
            {sprintf('Recall (low): %.2f%%', metrics_bad.Recall*100)};
            {sprintf('F1-Score (low): %.2f%%', metrics_bad.F1Score*100)};
            {sprintf('Specificity (high): %.2f%%', metrics_good.Specificity*100)};
            {sprintf('Precision (high): %.2f%%', metrics_good.Precision*100)};
            {sprintf('Recall (high): %.2f%%', metrics_good.Recall*100)};
            {sprintf('F1-Score (high): %.2f%%', metrics_good.F1Score*100)}];
        drawnow;
        trainedInfo = struct();
        trainedInfo.training_info = info;
        trainedInfo.confusion_matrix = cm;
        trainedInfo.test_accuracy = accuracy;
        trainedInfo.test_metrics_bad = metrics_bad;
        trainedInfo.test_metrics_good = metrics_good;
        trainedInfo.predicted_labels = predictedLabels;
        % package performance_metrics struct
        performance_metrics = struct();
        performance_metrics.confusion_matrix = cm;
        performance_metrics.test_accuracy = accuracy;
        performance_metrics.metrics_bad = metrics_bad;
        performance_metrics.metrics_good = metrics_good;
        performance_metrics.classNames = classNames;
        % save to global for save button
        last_performance_metrics = performance_metrics;
        % enable save button
        btn_save_compare.Enable = 'on';
    end

    % ======================== training function (EfficientNetB0) ========================
    function [trainedNet, trainedInfo] = train_efficientnetb0_func(training_dir, info_area)
        info_area.Value = {'======= EfficientNet-B0 Training ======='}; drawnow;
        % load pre-split dataset
        dataset_mat_path = fullfile(training_dir, 'DL_dataset.mat');
        if exist(dataset_mat_path, 'file')
            load(dataset_mat_path, 'trainImgs', 'valiImgs', 'testImgs');
        else
            error('DL_dataset.mat not found in %s', training_dir);
        end
        classNames = categories(trainImgs.Labels);
        numClasses = numel(classNames);
        
        % data augmentation
        imageAugmenter = imageDataAugmenter(...
            'RandXTranslation', [-10 10], ...
            'RandYTranslation', [-10 10], ...
            'RandScale', [0.9 1.1], ...
            'RandXShear', [-10 10], ...
            'RandYShear', [-10 10]);
        
        % data augmentation (train only) - EfficientNetB0 needs 224x224
        inputSize = [224 224 3];
        augTrain = augmentedImageDatastore(inputSize(1:2), trainImgs, 'DataAugmentation', imageAugmenter);
        augVali = augmentedImageDatastore(inputSize(1:2), valiImgs);
        augTest = augmentedImageDatastore(inputSize(1:2), testImgs);
        
        net = efficientnetb0;
        lgraph = layerGraph(net);
        fcLayerName = 'efficientnet-b0|model|head|dense|MatMul';
        classLayerName = 'classification';
        newFCLayer = fullyConnectedLayer(numClasses, 'Name', 'new_fc', ...
            'WeightLearnRateFactor', 20, 'BiasLearnRateFactor', 20);
        lgraph = replaceLayer(lgraph, fcLayerName, newFCLayer);
        newClassLayer = classificationLayer('Name', 'new_classoutput');
        lgraph = replaceLayer(lgraph, classLayerName, newClassLayer);
        options = trainingOptions('adam', ...
            'InitialLearnRate', 0.0001, ...
            'MaxEpochs', 50, ...
            'MiniBatchSize', 32, ...
            'Shuffle', 'every-epoch', ...
            'ValidationData', augVali, ...
            'ValidationFrequency', floor(numel(trainImgs.Files)/32), ...
            'ValidationPatience', 5, ...
            'L2Regularization', 1e-4, ...
            'LearnRateSchedule', 'piecewise', ...
            'LearnRateDropFactor', 0.1, ...
            'LearnRateDropPeriod', 10, ...
            'Verbose', true, ...
            'Plots', 'none', ...
            'ExecutionEnvironment', 'auto');
        tic_train = tic;
        info_area.Value = [info_area.Value; 'Training EfficientNet-B0...']; drawnow;
        [trainedNet, info] = trainNetwork(augTrain, lgraph, options);
        train_time = toc(tic_train);
        info_area.Value = [info_area.Value; {''}]; drawnow;
        info_area.Value = [info_area.Value; sprintf('== Training complete (time: %.2f min) ==', train_time/60)]; drawnow;
        info_area.Value = [info_area.Value; sprintf('Best Val Accuracy = %.2f%%', max(info.ValidationAccuracy))]; drawnow;
        info_area.Value = [info_area.Value; sprintf('Final Train Accuracy = %.2f%%', info.TrainingAccuracy(end))]; drawnow;
        trueLabels = testImgs.Labels;
        predictedLabels = classify(trainedNet, augTest);
        cm = confusionmat(trueLabels, predictedLabels);
        classNames = categories(trueLabels);
        [accuracy, metrics_bad] = evaluate_model(predictedLabels, trueLabels, "bad");
        [~, metrics_good] = evaluate_model(predictedLabels, trueLabels, "good");

        info_area.Value = [info_area.Value;
            {''};
            {'----- Test results -----'};
            {sprintf('Test Accuracy: %.2f%%', accuracy*100)};
            {sprintf('Specificity (low): %.2f%%', metrics_bad.Specificity*100)};
            {sprintf('Precision (low): %.2f%%', metrics_bad.Precision*100)};
            {sprintf('Recall (low): %.2f%%', metrics_bad.Recall*100)};
            {sprintf('F1-Score (low): %.2f%%', metrics_bad.F1Score*100)};
            {sprintf('Specificity (high): %.2f%%', metrics_good.Specificity*100)};
            {sprintf('Precision (high): %.2f%%', metrics_good.Precision*100)};
            {sprintf('Recall (high): %.2f%%', metrics_good.Recall*100)};
            {sprintf('F1-Score (high): %.2f%%', metrics_good.F1Score*100)}];
        drawnow;
        trainedInfo = struct();
        trainedInfo.training_info = info;
        trainedInfo.confusion_matrix = cm;
        trainedInfo.test_accuracy = accuracy;
        trainedInfo.test_metrics_bad = metrics_bad;
        trainedInfo.test_metrics_good = metrics_good;
        trainedInfo.predicted_labels = predictedLabels;
        % package performance_metrics struct
        performance_metrics = struct();
        performance_metrics.confusion_matrix = cm;
        performance_metrics.test_accuracy = accuracy;
        performance_metrics.metrics_bad = metrics_bad;
        performance_metrics.metrics_good = metrics_good;
        performance_metrics.classNames = classNames;
        % save to global for save button
        last_performance_metrics = performance_metrics;
        % enable save button
        btn_save_compare.Enable = 'on';
    end
    
    %% ========================= visualization area functions =========================
    function CreateTrainingVisualizationArea()
        % remove blank label
        delete(blank_label);
        
        % get test subject names
        test_sub_names = {};
        for i = 1:length(unique_test_subjects)
            sub_idx = unique_test_subjects(i);
            test_sub_names{i} = oxyHb_data{sub_idx}.folder_name;
        end
        
        % calculate page info
        n_channels = size(oxyHb_data{1}.oxyHb, 2);
        channels_per_page = 5;
        total_pages = ceil(n_channels / channels_per_page);
        vis_current_page = 1; % reset to first page
        
        % calculate CV and SCI results for all subs and channels
        cv_results = cell(length(unique_test_subjects), n_channels);
        sci_results = cell(length(unique_test_subjects), n_channels);
        
        for sub_idx = 1:length(unique_test_subjects)
            current_sub = unique_test_subjects(sub_idx);
            data = oxyHb_data{current_sub};
            
            % calculate CV results
            try
                d = data.d;
                CV_badCh_idx = check_channel_quality_COV_SG(d);
                for ch = 1:n_channels
                    if ch <= length(CV_badCh_idx)
                        if CV_badCh_idx(ch)
                            cv_results{sub_idx, ch} = 'bad';
                        else
                            cv_results{sub_idx, ch} = 'good';
                        end
                    else
                        cv_results{sub_idx, ch} = 'unknown';
                    end
                end
            catch
                for ch = 1:n_channels
                    cv_results{sub_idx, ch} = 'error';
                end
            end
            
            % calculate SCI results
            try
                rawDataStruct.d = data.d;
                rawDataStruct.t = data.t;
                rawDataStruct.s = data.s;
                rawDataStruct.SD = data.SD;
                
                qualityMatrices = qtnirs(rawDataStruct, 'conditionsMask', 'resting', 'guiFlag', 0);
                bad_links = qualityMatrices.bad_links;
                
                for ch = 1:n_channels
                    if ismember(ch, bad_links)
                        sci_results{sub_idx, ch} = 'bad';
                    else
                        sci_results{sub_idx, ch} = 'good';
                    end
                end
            catch
                for ch = 1:n_channels
                    sci_results{sub_idx, ch} = 'error';
                end
            end
        end
        
        % --------------------------- top control row ---------------------------
        control_row = uigridlayout(right_layout, [1,9]);
        control_row.Layout.Row = 1;
        control_row.Layout.Column = 1;
        control_row.ColumnWidth = {20, '1.2x', 0, '3.2x', 0, '1x', 5, '1x', 20};
        control_row.Padding = [0, 0, 0, 0]; % left bottom right top
        
        % subject dropdown (test subjects only)
        vis_sub_dropdown = uidropdown(control_row, 'Items', test_sub_names, 'FontSize', 17, 'Enable', 'on');
        vis_sub_dropdown.Layout.Row = 1;
        vis_sub_dropdown.Layout.Column = 2;
        vis_sub_dropdown.ValueChangedFcn = @(src,event) SubjectSelectionChanged();
        
        % center label
        vis_info_label = uilabel(control_row, 'Text', 'Quality assessment - Page 1/1 (Ch 1-5)', 'FontSize', 19, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        vis_info_label.Layout.Row = 1;
        vis_info_label.Layout.Column = 4;
        
        % page nav buttons
        vis_prev_btn = uibutton(control_row, 'Text', char(8592), 'FontSize', 24, 'FontWeight', 'bold');
        vis_prev_btn.Layout.Row = 1;
        vis_prev_btn.Layout.Column = 6;
        vis_prev_btn.ButtonPushedFcn = @(src,event) ChangeTrainingPage(-1);
        
        vis_next_btn = uibutton(control_row, 'Text', char(8594), 'FontSize', 24, 'FontWeight', 'bold');
        vis_next_btn.Layout.Row = 1;
        vis_next_btn.Layout.Column = 8;
        vis_next_btn.ButtonPushedFcn = @(src,event) ChangeTrainingPage(1);

        % ----------------- bottom image area 6x5 (with header row) -------------------------
        vis_image_grid = uigridlayout(right_layout, [6,5]);
        vis_image_grid.Layout.Row = 2;
        vis_image_grid.Layout.Column = 1;
        vis_image_grid.RowHeight = {30, '1x','1x','1x','1x','1x'};
        vis_image_grid.ColumnWidth = {'0.8x', '3.5x', '0.6x', '0.6x', '0.6x'};
        vis_image_grid.RowSpacing = 2;
        vis_image_grid.ColumnSpacing = 5;
        
        % create header row
        header_ch = uilabel(vis_image_grid, 'Text', 'Channel (color: GT)', 'FontSize', 14, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        header_ch.Layout.Row = 1;
        header_ch.Layout.Column = 1;
        header_ch.WordWrap = 'on';
        
        header_plot = uilabel(vis_image_grid, 'Text', 'OxyHb Plot (color: Pred)', 'FontSize', 14, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        header_plot.Layout.Row = 1;
        header_plot.Layout.Column = 2;
        header_plot.WordWrap = 'on';

        header_quality = uilabel(vis_image_grid, 'Text', 'Quality % (color: Pred)', 'FontSize', 14, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        header_quality.Layout.Row = 1;
        header_quality.Layout.Column = 3;
        header_quality.WordWrap = 'on';

        header_cv = uilabel(vis_image_grid, 'Text', 'CV (color: Pred)', 'FontSize', 14, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        header_cv.Layout.Row = 1;
        header_cv.Layout.Column = 4;
        header_cv.WordWrap = 'on';

        header_sci = uilabel(vis_image_grid, 'Text', 'SCI (color: Pred)', 'FontSize', 14, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        header_sci.Layout.Row = 1;
        header_sci.Layout.Column = 5;
        header_sci.WordWrap = 'on';

        % 5 rows, each with 5 cols: Channel Label, OxyHb Plot, Quality %, CV, SCI
        vis_ch_labels = cell(5,1);
        vis_axes_array = cell(5,1);
        vis_q_labels = cell(5,1);
        vis_cv_labels = cell(5,1);
        vis_sci_labels = cell(5,1);
        
        for i = 1:5
            % channel label
            vis_ch_labels{i} = uilabel(vis_image_grid, 'Text', sprintf('Ch %d', i), 'FontSize', 16, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
            vis_ch_labels{i}.Layout.Row = i + 1;  % +1 because row 1 is header
            vis_ch_labels{i}.Layout.Column = 1;
            
            % oxyHb plot axes
            vis_axes_array{i} = uiaxes(vis_image_grid);
            vis_axes_array{i}.Layout.Row = i + 1;
            vis_axes_array{i}.Layout.Column = 2;
            vis_axes_array{i}.XTick = [];
            vis_axes_array{i}.YTick = [];
            vis_axes_array{i}.Box = 'on';
            
            % quality % label
            vis_q_labels{i} = uilabel(vis_image_grid, 'Text', '--- %', 'FontSize', 16, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
            vis_q_labels{i}.Layout.Row = i + 1;
            vis_q_labels{i}.Layout.Column = 3;
            
            % cv label
            vis_cv_labels{i} = uilabel(vis_image_grid, 'Text', '---', 'FontSize', 16, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
            vis_cv_labels{i}.Layout.Row = i + 1;
            vis_cv_labels{i}.Layout.Column = 4;
            
            % sci label
            vis_sci_labels{i} = uilabel(vis_image_grid, 'Text', '---', 'FontSize', 16, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
            vis_sci_labels{i}.Layout.Row = i + 1;
            vis_sci_labels{i}.Layout.Column = 5;
        end
        
        % set keyboard callback
        set(fig, 'KeyPressFcn', @(src,event) HandleTrainingKeyPress(event));
        
        % init display
        UpdateTrainingVisualization();
    end

    function SubjectSelectionChanged()
        % reset to first page when switching subject
        vis_current_page = 1;
        UpdateTrainingVisualization();
    end

    function UpdateTrainingVisualization()
        % check required variables exist
        if isempty(test_sub_names) || isempty(vis_sub_dropdown) || ~isvalid(vis_sub_dropdown)
            return;
        end
        
        % get current selected subject
        current_sub_idx = find(strcmp(test_sub_names, vis_sub_dropdown.Value));
        if isempty(current_sub_idx)
            return;
        end
        current_sub = unique_test_subjects(current_sub_idx);
        
        % update title
        start_ch = (vis_current_page - 1) * channels_per_page + 1;
        end_ch = min(vis_current_page * channels_per_page, n_channels);
        vis_info_label.Text = sprintf('Quality assessment - Page %d/%d (Ch %d-%d)', vis_current_page, total_pages, start_ch, end_ch);
        
        % get oxyHb data
        data = oxyHb_data{current_sub};
        oxyHb = data.oxyHb;
        Sch = data.Sch; 
        
        % update each row
        for i = 1:5
            ch_idx = (vis_current_page - 1) * channels_per_page + i;
            
            if ch_idx <= n_channels
                % count true labels for this channel's segments
                ch_true_labels = [];
                for seg = 1:n_segments
                    sub_seg_indices = find(test_subjects == current_sub & test_label_struct.channels == ch_idx & test_label_struct.segments == seg);
                    if ~isempty(sub_seg_indices)
                        ch_true_labels = [ch_true_labels; true_labels(sub_seg_indices)];
                    end
                end
                % determine good/bad majority
                n_good = sum(ch_true_labels == 'good');
                n_bad = sum(ch_true_labels == 'bad');
                if n_good >= n_bad
                    ch_font_col = [0, 0.7, 0];
                else
                    ch_font_col = [0.8, 0, 0];
                end
                
                % channel label color based on true labels only
                vis_ch_labels{i}.FontColor = ch_font_col;
                
                % channel name text
                if ismember(ch_idx, Sch)
                    vis_ch_labels{i}.Text = sprintf('Ch %d (short)', ch_idx);
                else
                    vis_ch_labels{i}.Text = sprintf('Ch %d (long)', ch_idx);
                end
                vis_ch_labels{i}.Visible = 'on';
                
                % calculate quality percentage for this channel
                ch_predictions = [];
                for seg = 1:n_segments
                    sub_seg_indices = find(test_subjects == current_sub & test_label_struct.channels == ch_idx & test_label_struct.segments == seg);
                    if ~isempty(sub_seg_indices)
                        ch_predictions = [ch_predictions; predicted_labels(sub_seg_indices)];
                    end
                end
                
                if ~isempty(ch_predictions)
                    good_count = sum(ch_predictions == 'good');
                    total_count = length(ch_predictions);
                    quality_percent = (good_count / total_count) * 100;
                    vis_q_labels{i}.Text = sprintf('%.1f%%', quality_percent);
                    % color based on quality percentage
                    if quality_percent >= 50  % over 50% considered good
                        vis_q_labels{i}.FontColor = [0, 0.7, 0]; % green
                    else
                        vis_q_labels{i}.FontColor = [0.8, 0, 0]; % red
                    end
                else
                    vis_q_labels{i}.Text = '--- %';
                    vis_q_labels{i}.FontColor = [0.5, 0.5, 0.5]; % gray for no data
                end
                vis_q_labels{i}.Visible = 'on';
                
                % use calculated CV results
                current_sub_in_unique = find(unique_test_subjects == current_sub);
                if ~isempty(current_sub_in_unique) && current_sub_in_unique <= size(cv_results, 1) && ch_idx <= size(cv_results, 2)
                    cv_result = cv_results{current_sub_in_unique, ch_idx};
                    if strcmp(cv_result, 'bad')
                        vis_cv_labels{i}.Text = 'Low';
                        vis_cv_labels{i}.FontColor = [0.8, 0, 0]; % red
                    elseif strcmp(cv_result, 'good')
                        vis_cv_labels{i}.Text = 'High';
                        vis_cv_labels{i}.FontColor = [0, 0.7, 0]; % green
                    else
                        vis_cv_labels{i}.Text = '---';
                        vis_cv_labels{i}.FontColor = [0.5, 0.5, 0.5]; % gray
                    end
                else
                    vis_cv_labels{i}.Text = '---';
                    vis_cv_labels{i}.FontColor = [0.5, 0.5, 0.5]; % gray
                end
                vis_cv_labels{i}.Visible = 'on';
                
                % use calculated SCI results
                if ~isempty(current_sub_in_unique) && current_sub_in_unique <= size(sci_results, 1) && ch_idx <= size(sci_results, 2)
                    sci_result = sci_results{current_sub_in_unique, ch_idx};
                    if strcmp(sci_result, 'bad')
                        vis_sci_labels{i}.Text = 'Low';
                        vis_sci_labels{i}.FontColor = [0.8, 0, 0]; % red
                    elseif strcmp(sci_result, 'good')
                        vis_sci_labels{i}.Text = 'High';
                        vis_sci_labels{i}.FontColor = [0, 0.7, 0]; % green
                    else
                        vis_sci_labels{i}.Text = '---';
                        vis_sci_labels{i}.FontColor = [0.5, 0.5, 0.5]; % gray
                    end
                else
                    vis_sci_labels{i}.Text = '---';
                    vis_sci_labels{i}.FontColor = [0.5, 0.5, 0.5]; % gray
                end
                vis_sci_labels{i}.Visible = 'on';
                
                % plot oxyHb data
                ax = vis_axes_array{i};
                ax.Visible = 'on'; 
                cla(ax);
                ch_data = oxyHb(:, ch_idx);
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
                    data_range = 1; 
                end
                y_margin = 0.1 * data_range;
                bg_y_min = data_min - y_margin;
                bg_y_max = data_max + y_margin;
                
                for seg = 1:n_segments
                    start_idx = (seg-1)*segment_length+1;
                    end_idx = min(seg*segment_length, data_length);
                    seg_indices = find(test_subjects == current_sub & test_label_struct.channels == ch_idx & test_label_struct.segments == seg);
                    if ~isempty(seg_indices)
                        seg_prediction = predicted_labels(seg_indices(1));
                        seg_prediction_str = char(seg_prediction);
                        if strcmp(seg_prediction_str, 'good')
                            bg_color = [0.8, 1, 0.8]; % light green
                        else
                            bg_color = [1, 0.8, 0.8]; % light red
                        end
                        t_start = t(start_idx);
                        t_end = t(end_idx);
                        
                        % use fill to draw background rectangle
                        fill(ax, [t_start, t_end, t_end, t_start], [bg_y_min, bg_y_min, bg_y_max, bg_y_max], ...
                            bg_color, 'FaceAlpha', 0.3, 'EdgeColor', 'none');
                    end
                end
                
                % draw data curve
                plot(ax, t, ch_data, 'Color', [0.2, 0.6, 1], 'LineWidth', 2);
                xlim(ax, [t(1), t(end)]);
                % set y axis range
                ylim(ax, [bg_y_min, bg_y_max]);
                hold(ax, 'off');
                
                xlabel(ax, 'Time (s)');
                ylabel(ax, 'OxyHb');
                grid(ax, 'on');
                ax.XTickMode = 'auto';
                ax.YTickMode = 'auto';
                ax.GridAlpha = 0.3;
                ax.MinorGridAlpha = 0.1;
            else
                vis_ch_labels{i}.Visible = 'off';
                vis_q_labels{i}.Visible = 'off';
                vis_cv_labels{i}.Visible = 'off';
                vis_sci_labels{i}.Visible = 'off';
                cla(vis_axes_array{i});
                vis_axes_array{i}.Visible = 'off';  
            end
        end
    end

    function ChangeTrainingPage(direction)
        new_page = vis_current_page + direction;
        if new_page >= 1 && new_page <= total_pages
            vis_current_page = new_page;
            UpdateTrainingVisualization();
        end
    end

    function HandleTrainingKeyPress(event)
        switch event.Key
            case 'leftarrow'
                ChangeTrainingPage(-1);
            case 'rightarrow'
                ChangeTrainingPage(1);
        end
    end
    
    function SaveResults()
        % clear textarea first
        info_area.Value = {''};
        drawnow;
        if isempty(trainedNet) || isempty(trainedInfo)
            info_area.Value = {'No training results to save. Please train a model first.'}; 
            drawnow;
            return;
        end
        timestamp = datestr(now, 'yyyymmdd_HHMMSS');
        try
            info_area.Value = {'========= Saving Results ========='; ''; 'Saving results...'}; 
            drawnow;
            testset_labels = struct();
            % save performance_metrics struct
            if exist('last_performance_metrics', 'var') && ~isempty(last_performance_metrics)
                performance_metrics = last_performance_metrics;
            else
                performance_metrics = struct();
            end
            filename = sprintf('training_results_%s.mat', timestamp);
            filepath = fullfile(parent_dir, filename);
            save(filepath, 'trainedNet', 'trainedInfo', 'testset_labels', 'performance_metrics');
            info_area.Value = [info_area.Value; {''}; {'========= Save Complete ========='}; ...
                sprintf('File saved: %s', filename); ...
                sprintf('Location: %s', parent_dir); ...
                {''}; {'Saved contents:'}; ...
                {'  - trainedNet: trained neural network'}; ...
                {'  - trainedInfo: training information and metrics'}; ...
                {'  - testset_labels: quality assessment results'}; ...
                {'  - performance_metrics: test metrics and confusion matrix'}; ...
                {'    * confusion_matrix'}; ...
                {'    * test_accuracy'}; ...
                {'    * metrics_bad'}; ...
                {'    * metrics_good'}; ...
                {'    * classNames'}; ...
                {'    * ...'}];
            drawnow;
        catch ME
            info_area.Value = [info_area.Value; {'[Error] Failed to save results.'}];
        end
    end
end

function [accuracy, metrics] = evaluate_model(predictedLabels, trueLabels, positiveClassName)
    accuracy = mean(predictedLabels == trueLabels);
    metrics = calculate_binary_metrics(trueLabels, predictedLabels, positiveClassName);
    metrics.PositiveClassName = positiveClassName;
end

function metrics = calculate_binary_metrics(Y_true, Y_pred, positive_class_name)
    Y_true = categorical(Y_true);
    Y_pred = categorical(Y_pred);
    positive_class_name = categorical(positive_class_name);
    TP = sum(Y_pred == positive_class_name & Y_true == positive_class_name);
    FP = sum(Y_pred == positive_class_name & Y_true ~= positive_class_name);
    FN = sum(Y_pred ~= positive_class_name & Y_true == positive_class_name);
    TN = sum(Y_pred ~= positive_class_name & Y_true ~= positive_class_name);
    precision = TP / (TP + FP); if (TP + FP) == 0; precision = 0; end
    recall = TP / (TP + FN); if (TP + FN) == 0; recall = 0; end
    specificity = TN / (TN + FP); if (TN + FP) == 0; specificity = 0; end
    f1Score = 2 * (precision * recall) / (precision + recall); if (precision + recall) == 0; f1Score = 0; end
    metrics = struct('Precision', precision, 'Recall', recall, 'F1Score', f1Score, 'Specificity', specificity);
end 

