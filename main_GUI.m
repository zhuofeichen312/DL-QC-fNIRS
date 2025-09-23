function load_gui()
    % ================== fNIRS Dataset Loading GUI ====================
    % GUI for loading fNIRS dataset
    clc;
    clear;
    
    % ======================= Global Variables Init =======================
    % global vars
    global data_info oxyHb_data subfolders sampling_rate data_folder_path
    
    % init global vars
    data_info = [];
    oxyHb_data = [];
    subfolders = [];
    sampling_rate = 8.719308035714286; % default 7.8125 8.719308035714286
    
    % ========== Default heartbeat range setting ==========
    default_HB_range = [1.7, 3]; % default: adult 1.7 3  neonate 1.7 2.5
    setappdata(0, 'default_HB_range', default_HB_range);
    
    % ======================= Main Window Creation =======================
    fig = uifigure('Name', 'Load fNIRS Dataset', ...
                   'Position', [100, 100, 600, 500], ...
                   'Resize', 'on');
    
    % 2x2 layout
    main_layout = uigridlayout(fig, [2, 2]);
    main_layout.RowHeight = {200, '1x'};
    main_layout.ColumnWidth = {'1x', '1x'};
    main_layout.RowSpacing = 10;
    main_layout.ColumnSpacing = 10;
    
    % left panel for params
    param_panel = uipanel(main_layout);
    param_panel.Layout.Row = 1;
    param_panel.Layout.Column = 1;
    param_layout = uigridlayout(param_panel, [2, 1]);
    param_layout.RowHeight = {'1x', '1x'};
    param_layout.ColumnWidth = {'1x'};
    param_layout.RowSpacing = 20;
    param_layout.ColumnSpacing = 10;
    
    % label for sampling rate
    sampling_rate_label = uilabel(param_layout);
    sampling_rate_label.Layout.Row = 1;
    sampling_rate_label.Layout.Column = 1;
    sampling_rate_label.Text = {'Sampling Rate (Hz)'};
    sampling_rate_label.FontSize = 18;
    sampling_rate_label.HorizontalAlignment = 'center';
    
    % input box for sampling rate
    sampling_rate_edit = uieditfield(param_layout, 'numeric');
    sampling_rate_edit.Layout.Row = 2;
    sampling_rate_edit.Layout.Column = 1; 
    sampling_rate_edit.Value = sampling_rate;
    sampling_rate_edit.FontSize = 20;
    sampling_rate_edit.HorizontalAlignment = 'center';
    sampling_rate_edit.ValueChangedFcn = @update_sampling_rate;
    sampling_rate_edit.Limits = [0, inf];
    sampling_rate_edit.RoundFractionalValues = 'off';
    
    % right panel for buttons
    button_panel = uipanel(main_layout);
    button_panel.Layout.Row = 1;
    button_panel.Layout.Column = 2;
    button_layout = uigridlayout(button_panel, [2, 1]);
    button_layout.RowHeight = {'1x', '1x'};
    button_layout.ColumnWidth = {'1x'};
    load_button = uibutton(button_layout);
    load_button.Layout.Row = 1;
    load_button.Layout.Column = 1;
    load_button.Text = 'Load';
    load_button.FontSize = 24;
    load_button.FontWeight = 'bold';
    load_button.ButtonPushedFcn = @load_data;
    next_button = uibutton(button_layout);
    next_button.Layout.Row = 2;
    next_button.Layout.Column = 1;
    next_button.Text = 'Next';
    next_button.FontSize = 20;
    next_button.FontWeight = 'bold';
    next_button.Enable = 'off';
    next_button.ButtonPushedFcn = @(src,evt) next_main();
    
    % bottom info panel
    info_panel = uipanel(main_layout);
    info_panel.Layout.Row = 2;
    info_panel.Layout.Column = [1, 2];
    info_layout = uigridlayout(info_panel, [1, 1]);
    info_layout.RowHeight = {'1x'};
    info_layout.ColumnWidth = {'1x'};
    info_textarea = uitextarea(info_layout);
    info_textarea.Layout.Row = 1;
    info_textarea.Layout.Column = 1;
    info_textarea.Value = {
        'Select the Main Dataset Folder'
        ''
        'Each subject should contain:'
        '  .nirs, .snirf, or .mat file containing:'
        '  • required: d, SD'
        '  • optional: s, t, aux, age'
        ''
        'Example 1 (subfolders):'
        '  • DatasetFolder/Subject1/ .nirs, .snirf, or .mat'
        'Example 2 (files directly):'
        '  • DatasetFolder/Subject1.nirs or .snirf or .mat'
    };
    info_textarea.FontSize = 18;
    info_textarea.Editable = false;
    info_textarea.BackgroundColor = [0.94 0.94 0.94];
    info_textarea.HorizontalAlignment = 'left';
    
    setappdata(fig, 'info_label', info_textarea);
    setappdata(fig, 'sampling_rate_edit', sampling_rate_edit);
    setappdata(fig, 'load_button', load_button);
    setappdata(fig, 'next_button', next_button);
    
    % ======================= Callback Functions =======================
    % ---------------------- Data Loading Callback ----------------------
    function load_data(~, ~)
        % keep window on top
        figure(fig);
        drawnow expose;
        
        % get data folder
        data_folder = uigetdir('', 'Select Data Folder');
        if data_folder == 0
            return;
        end
        
        % keep window on top again
        if isvalid(fig)
            figure(fig);
            drawnow expose;
        end
        
        % save folder path
        data_folder_path = data_folder;
        setappdata(fig, 'data_folder_path', data_folder);
        setappdata(0, 'data_folder_path_global', data_folder);
        
        try
            % add path
            parent_dir = fileparts(data_folder);
            addpath(genpath(parent_dir));
            
            % update progress
            info_textarea.Value = {'Loading and processing data...'};
            drawnow;  % refresh GUI
            info_textarea.Value = info_textarea.Value;  % scroll down (not working)
            
            % process data
            process_data_folder(data_folder, info_textarea);
            
            % show info
            if ~isempty(data_info)
                % add dataset info
                if isempty(data_info.Sch)
                    sch_str = 'none';
                else
                    sch_str = mat2str(data_info.Sch);
                end
                if isempty(data_info.Lch)
                    lch_str = 'none';
                else
                    lch_str = mat2str(data_info.Lch);
                end
                dataset_info_lines = {
                    '',
                    '========== Dataset Information ==========',
                    sprintf('Number of subjects: %d', data_info.n_subjects),
                    sprintf('Number of channels: %d', data_info.n_channels),
                    'Short channels:',
                    sch_str,
                    'Long channels:',
                    lch_str,
                    sprintf('Sampling rate: %.4f Hz', data_info.sampling_rate),
                };
                info_textarea.Value = [info_textarea.Value; dataset_info_lines];
                next_button.Enable = 'on';
            end
        catch ME

            % print error to command window
            fprintf('\n=== ERROR ===\n');
            fprintf('Error Processing Data: %s\n', ME.message);
            fprintf('File: %s\n', ME.stack(1).file);
            fprintf('Line: %d\n', ME.stack(1).line);
            fprintf('=============\n\n');
            
            % show error in text area
            info_textarea.Value = {sprintf('Error: %s\nCheck command window for details.', ME.message)};
        end
    end
    
    function next_main()
        close(fig);
        main_gui();
    end

    function update_sampling_rate(src, ~)
        sampling_rate = src.Value;
    end
end

% ======================= Data Processing Functions =======================
function process_data_folder(data_folder, info_textarea)
    % process folder (subfolders or files directly)
    global data_info oxyHb_data subfolders sampling_rate

    % get folder contents
    dir_content = dir(data_folder);
    
    % filter out hidden files (starting with '.' or '._')
    if ~isempty(dir_content)
        valid_mask = true(size(dir_content));
        for i = 1:length(dir_content)
            filename = dir_content(i).name;
            % filter out '.', '..', and any files starting with '.' or '._'
            if startsWith(filename, '.') || startsWith(filename, '._')
                valid_mask(i) = false;
            end
        end
        dir_content = dir_content(valid_mask);
    end
    
    is_dir = [dir_content.isdir];

    % check for .nirs, .mat, or .snirf files first
    file_mask = ~[dir_content.isdir];
    files = dir_content(file_mask);
    is_nirs = endsWith({files.name}, '.nirs', 'IgnoreCase', true);
    is_mat = endsWith({files.name}, '.mat', 'IgnoreCase', true);
    is_snirf = endsWith({files.name}, '.snirf', 'IgnoreCase', true);
    files = files(is_nirs | is_mat | is_snirf);
    if ~isempty(files)
        % files directly in folder
        filenames = {files.name};
        filenames_sorted = natsortfiles(filenames);
        [~, sort_idx] = ismember(filenames_sorted, filenames);
        files = files(sort_idx);
        n_files = length(files);
        oxyHb_data = cell(n_files, 1);
        subfolders = files; % keep compatibility
        progress_messages = {'Processing data...'};
        for i = 1:n_files
            data_file = fullfile(data_folder, files(i).name);
            [~, sub_name, ~] = fileparts(files(i).name);
            sub_name_with_idx = sprintf('Sub_%02d_%s', i, sub_name);
            oxyHb_data{i} = process_single_data(data_file, sub_name_with_idx);
            progress_str = sprintf('Loading Sub %d/%d: %s...', i, n_files, sub_name_with_idx);
            progress_messages{end+1} = progress_str;
            if ~isempty(info_textarea)
                try
                    info_textarea.Value = progress_messages;
                    drawnow;
                catch
                end
            end
        end
    else
        % subfolders
        data_subfolders = dir_content([dir_content.isdir]); % folders only
        foldernames = {data_subfolders.name};
        foldernames_sorted = natsortfiles(foldernames);
        [~, sort_idx] = ismember(foldernames_sorted, foldernames);
        data_subfolders = data_subfolders(sort_idx);
        subfolders = data_subfolders;
        n_subfolders = length(data_subfolders);
        oxyHb_data = cell(n_subfolders, 1);
        progress_messages = {'Processing data...'};
        for i = 1:n_subfolders
            folder_name = data_subfolders(i).name;
            input_folder = fullfile(data_folder, folder_name);
            % find data files
            nirs_files = dir(fullfile(input_folder, '*.nirs'));
            mat_files = dir(fullfile(input_folder, '*.mat'));
            snirf_files = dir(fullfile(input_folder, '*.snirf'));
            if ~isempty(nirs_files)
                data_file = fullfile(input_folder, nirs_files(1).name);
            elseif ~isempty(mat_files)
                data_file = fullfile(input_folder, mat_files(1).name);
            elseif ~isempty(snirf_files)
                data_file = fullfile(input_folder, snirf_files(1).name);
            else
                error('No .nirs, .mat, or .snirf files found in folder: %s', folder_name);
            end
            sub_name_with_idx = sprintf('Sub_%02d_%s', i, folder_name);
            oxyHb_data{i} = process_single_data(data_file, sub_name_with_idx);
            progress_str = sprintf('Loading Sub %d/%d: %s...', i, n_subfolders, sub_name_with_idx);
            progress_messages{end+1} = progress_str;
            if ~isempty(info_textarea)
                try
                    info_textarea.Value = progress_messages;
                    drawnow;
                catch
                end
            end
        end
    end

    % calc data info
    if ~isempty(oxyHb_data)
        first_data = oxyHb_data{1};
        data_info = struct('n_subjects', length(oxyHb_data), ...
                          'n_channels', size(first_data.oxyHb, 2), ...
                          'n_sch', length(first_data.Sch), ...
                          'n_lch', length(first_data.Lch), ...
                          'Sch', first_data.Sch, ...
                          'Lch', first_data.Lch, ...
                          'sampling_rate', sampling_rate);
        if ~isempty(info_textarea)
            try
                info_textarea.Value = {'All subjects loaded successfully!'};
                drawnow;
            catch
            end
        end
    end
end

function out = process_single_data(data_file, sub_name)
    global sampling_rate
    [~,~,ext] = fileparts(data_file);
    if strcmpi(ext, '.nirs')
        import_from_Homer2(data_file);
        SD = evalin('base', 'SD');
        d = evalin('base', 'd');
        s = [];
        t = [];
        try s = evalin('base', 's'); catch, end
        try t = evalin('base', 't'); catch, end
    elseif strcmpi(ext, '.mat')
        mat_data = load(data_file);
        fn = fieldnames(mat_data);
        % case 1: direct SD, d fields
        if isfield(mat_data, 'SD') && isfield(mat_data, 'd')
            SD = mat_data.SD;
            d = mat_data.d;
            s = [];
            t = [];
            if isfield(mat_data, 's'), s = mat_data.s; end
            if isfield(mat_data, 't'), t = mat_data.t; end
        % case 2: nested in single struct
        elseif numel(fn) == 1 && isstruct(mat_data.(fn{1})) && isfield(mat_data.(fn{1}), 'SD') && isfield(mat_data.(fn{1}), 'd')
            S = mat_data.(fn{1});
            SD = S.SD;
            d = S.d;
            s = [];
            t = [];
            if isfield(S, 's'), s = S.s; end
            if isfield(S, 't'), t = S.t; end
        else
            error('No recognizable SD/d fields in %s', data_file);
        end
    elseif strcmpi(ext, '.snirf')
        % Load SNIRF and map to .nirs-style d and SD
        snirfObj = SnirfClass(data_file);
        D = snirfObj.data(1);
        Y = D.dataTimeSeries;               % T x M
        ml = D.measurementList;             % 1..M descriptors
        % Enforce raw time series per SNIRF spec (dataType 1–500)
        types = arrayfun(@(m) double(m.dataType), ml);
        is_raw = (types >= 1) & (types <= 500);
        if ~all(is_raw)
            error('SNIRF:NonRawTimeSeries', 'Found non-raw time series (dataType outside 1–500) or processed data. Please provide raw dataTimeSeries.');
        end
        d = Y; % use all channels from first data block
        % Build SD with Lambda, MeasList, and positions
        probe = snirfObj.probe;
        SD = struct();
        % wavelengths
        if isprop(probe, 'wavelengths')
            SD.Lambda = probe.wavelengths(:)';
        else
            SD.Lambda = [];
        end
        % positions: prefer 3D; if only 2D, pad z=0
        if isprop(probe, 'sourcePos3D') && ~isempty(probe.sourcePos3D)
            SD.SrcPos = probe.sourcePos3D;
        elseif isprop(probe, 'sourcePos2D') && ~isempty(probe.sourcePos2D)
            SD.SrcPos = [probe.sourcePos2D, zeros(size(probe.sourcePos2D,1),1)];
        else
            SD.SrcPos = [];
        end
        if isprop(probe, 'detectorPos3D') && ~isempty(probe.detectorPos3D)
            SD.DetPos = probe.detectorPos3D;
        elseif isprop(probe, 'detectorPos2D') && ~isempty(probe.detectorPos2D)
            SD.DetPos = [probe.detectorPos2D, zeros(size(probe.detectorPos2D,1),1)];
        else
            SD.DetPos = [];
        end
        % length unit: if LengthUnit is provided, convert to meters
        try
            md = snirfObj.metaDataTags;
            unitStr = '';
            if isprop(md, 'LengthUnit') && ~isempty(md.LengthUnit)
                unitStr = md.LengthUnit;
            elseif isprop(md, 'tags') && ~isempty(md.tags)
                tags = md.tags;
                if isstruct(tags)
                    if isfield(tags, 'LengthUnit') && ~isempty(tags.LengthUnit)
                        unitStr = tags.LengthUnit;
                    end
                else
                    try
                        unitStr = tags.LengthUnit;
                    catch
                    end
                end
            end
            % srcs and dets position unit
            if isstring(unitStr) || ischar(unitStr)
                SD.SpatialUnit = lower(strtrim(char(unitStr)));
            else
                SD.SpatialUnit = '';
            end
        catch
        end
        % MeasList
        n = numel(ml);
        ML = zeros(n, 4);
        for k = 1:n
            ML(k,1) = ml(k).sourceIndex;
            ML(k,2) = ml(k).detectorIndex;
            ML(k,3) = 1;
            if isprop(ml(k), 'wavelengthIndex') && ~isempty(ml(k).wavelengthIndex)
                ML(k,4) = ml(k).wavelengthIndex;
            else
                ML(k,4) = 1;
            end
        end
        SD.MeasList = ML;
        s = [];
        try
            t = D.time;
        catch
            t = [];
        end
    else
        error('Unsupported file type: %s', ext);
    end
    if isempty(s), s = zeros(size(d,1), 1); end
    if isempty(t), t = ((1:size(d,1))' * (1/sampling_rate)); end
    % Short channel judgement
    ML = SD.MeasList;
    if isfield(SD,'SrcPos') && isfield(SD,'DetPos') && ~isempty(SD.SrcPos) && ~isempty(SD.DetPos)
        % convert to mm according to SD.SpatialUnit
        try
            scale_to_mm = 1; % default is mm
            if isfield(SD,'SpatialUnit') && ~isempty(SD.SpatialUnit)
                u = lower(strtrim(char(SD.SpatialUnit)));
                if strcmp(u,'mm')
                    scale_to_mm = 1;
                elseif strcmp(u,'cm')
                    scale_to_mm = 10;
                elseif strcmp(u,'m')
                    scale_to_mm = 1000;     % 1 m = 1000 mm
                end
            end
            SD.SrcPos = SD.SrcPos * scale_to_mm;
            SD.DetPos = SD.DetPos * scale_to_mm;
            SD.SpatialUnit = 'mm';
        catch
        end
        nml = size(ML,1);
        dist_mm = nan(nml,1);
        for kk = 1:nml
            s_idx = ML(kk,1);
            d_idx = ML(kk,2);
            if s_idx <= size(SD.SrcPos,1) && d_idx <= size(SD.DetPos,1)
                diffv = SD.SrcPos(s_idx,:) - SD.DetPos(d_idx,:);
                dist_mm(kk) = sqrt(sum(diffv.^2));
            end
        end
        % coordinate error correction: if median distance is less than 5 mm, multiply by 10
        try
            valid = isfinite(dist_mm) & dist_mm>0;
            if any(valid) && median(dist_mm(valid)) < 5
                SD.SrcPos = SD.SrcPos * 10;
                SD.DetPos = SD.DetPos * 10;
                dist_mm = dist_mm * 10;
            end
        catch
        end
        short_thresh_mm = 10.0; % 10 mm
        isShort = dist_mm <= short_thresh_mm;
        Sch = find(isShort & (ML(:,4) == 1));
        Lch = setdiff(find(ML(:,4) == 1), Sch);
    else
        % no position information: no short channel
        Sch = [];
        Lch = find(ML(:,4) == 1);
    end
    d_cut = d;
    dod = hmrIntensity2OD(d_cut);
    dod(isnan(dod)) = 0;
    DPF = [6 6];
    age = [];
    if exist('mat_data','var') && isfield(mat_data,'age')
        age = mat_data.age;
    elseif exist('S','var') && isfield(S,'age')
        age = S.age;
    elseif evalin('base','exist("age","var")')
        age = evalin('base','age');
    end
    % calc DPF according to age (if is provided) (ref: Scholkmann, F., & Wolf, M. (2013))
    if ~isempty(age) && isfield(SD,'Lambda') && ~isnan(age)
        lambda = SD.Lambda;
        a = 223.3; b = 0.05624; c = 0.8493; d1 = -5.723e-7; e = 0.001245; f = -0.9025;
        DPF = a + b.*age.^c + d1.*lambda.^3 + e.*lambda.^2 + f.*lambda;
    end
    dc = hmrOD2Conc(dod, SD, DPF);
    A = dc(:,1,:);
    Acell = num2cell(A,[1 2]);
    Acell = reshape(Acell,size(A,3),1);
    oxyHb = cell2mat(Acell');
    d(isnan(d)) = 0;
    out = struct('oxyHb', oxyHb, 'Sch', Sch, 'Lch', Lch, ...
                 'folder_name', sub_name, 'SD', SD, 't', t, 's', s, 'd', d);
end

% ======================= Main Visualization Window Creation =======================
function main_gui()
    % main GUI window
    global oxyHb_data subfolders data_info data_folder_path
    
    % init vars
    subject_names_display = {};
    subject_names = {};
    
    % gen subject names with numbers
    foldernames = {subfolders.name};
    [~, sort_idx] = sort(lower(foldernames));
    foldernames = foldernames(sort_idx);
    subject_names_display = arrayfun(@(i) sprintf('%d. %s', i, foldernames{i}), 1:length(foldernames), 'UniformOutput', false);
    subject_names = foldernames;
    
    % ---------------------- Create Main Figure Window ----------------------
    main_fig = uifigure('Name', 'fNIRS Data Viewer', ...
                       'Position', [100, 50, 1400, 780], ...
                       'WindowState', 'normal');  % normal window
    
    % ---------------------- Main Layout Setup ----------------------
    main_layout = uigridlayout(main_fig, [2, 2]);
    main_layout.RowHeight = {50, '1x'};
    main_layout.ColumnWidth = {'4x', '1.2x'};
    main_layout.RowSpacing = 5;
    main_layout.ColumnSpacing = 10;
    
    % title bar
    info_bar_panel = uipanel(main_layout);
    info_bar_panel.Layout.Row = 1;
    info_bar_panel.Layout.Column = 1;
    info_bar_panel.Title = '';
    info_bar_layout = uigridlayout(info_bar_panel, [1,1]);
    info_bar_layout.RowHeight = {'1x'};
    info_bar_layout.ColumnWidth = {'1x'};
    info_bar = uilabel(info_bar_layout);
    info_bar.Layout.Row = 1;
    info_bar.Layout.Column = 1;
    info_bar.FontSize = 18;
    info_bar.FontWeight = 'bold';
    info_bar.Text = '';
    
    % plot area on left
    plot_panel = uipanel(main_layout);
    plot_panel.Layout.Row = 2;
    plot_panel.Layout.Column = 1;
    % start with 3x3 layout (for oxyHb data (not segmented), each channel per axis)
    plot_layout = uigridlayout(plot_panel, [3, 3]);
    plot_layout.RowSpacing = 5;
    plot_layout.ColumnSpacing = 5;
    
    % create 9 axes
    ax_handles = gobjects(9, 1);
    for i = 1:9
        ax_handles(i) = uiaxes(plot_layout);
        ax_handles(i).FontSize = 12;
        ax_handles(i).Box = 'on';
        cla(ax_handles(i));
        ax_handles(i).Visible = 'off';
    end
    
    % right control panel - 3 parts
    control_panel = uigridlayout(main_layout, [3,1]);
    control_panel.Layout.Row = [1,2];
    control_panel.Layout.Column = 2;
    control_panel.RowHeight = {'1.2x', '1x', '1.5x'};
    control_panel.ColumnWidth = {'1x'};
    control_panel.Padding = [0 0 0 0]; % left bottom right top
    control_panel.RowSpacing = 10;

    % top panel - subject/nav/segmentation
    top_panel = uipanel(control_panel);
    top_panel.Layout.Row = 1;
    top_panel.Layout.Column = 1;
    top_layout = uigridlayout(top_panel, [7,1]);
    top_layout.RowHeight = {20, 15, 40, 15, 50, 15, 45, 8, 20};
    top_layout.RowSpacing = 0;
    top_layout.Padding = [20 0 20 10]; % left bottom right top

    % subject selector
    subject_label = uilabel(top_layout);
    subject_label.Layout.Row = 1;
    subject_label.Layout.Column = 1;
    subject_label.Text = 'Select Subject:';
    subject_label.FontSize = 16;
    subject_label.FontWeight = 'bold';
    subject_label.VerticalAlignment = 'bottom';
    
    subject_dropdown = uidropdown(top_layout);
    subject_dropdown.Layout.Row = 3;
    subject_dropdown.Layout.Column = 1;
    subject_dropdown.Items = subject_names_display;
    names = subject_names_display;
    subject_dropdown.Value = names{1};
    subject_dropdown.FontSize = 16;
    subject_dropdown.ValueChangedFcn = @update_plot;
    
    % nav buttons
    nav_layout = uigridlayout(top_layout, [1, 2]);
    nav_layout.Layout.Row = 5;
    nav_layout.Layout.Column = 1;
    nav_layout.ColumnWidth = {'1x', '1x'};
    % nav_layout.RowHeight = {50};
    nav_layout.Padding = [0, 0, 0, 0]; % left bottom right top

    prev_button = uibutton(nav_layout);
    prev_button.Layout.Row = 1;
    prev_button.Layout.Column = 1;
    prev_button.Text = char(8592); % ←
    prev_button.FontSize = 26;
    prev_button.FontWeight = 'bold';
    prev_button.ButtonPushedFcn = @prev_page;

    next_button = uibutton(nav_layout);
    next_button.Layout.Row = 1;
    next_button.Layout.Column = 2;
    next_button.Text = char(8594); % →
    next_button.FontSize = 26;
    next_button.FontWeight = 'bold';
    next_button.ButtonPushedFcn = @next_page;
    
    % segmentation controls
    seg_row = uigridlayout(top_layout, [1, 2]);
    seg_row.Layout.Row = 7;
    seg_row.Layout.Column = 1;
    seg_row.ColumnWidth = {'1.5x', '1x'};
    % seg_row.RowHeight = {50};
    seg_row.Padding = [0, 0, 0, 0]; % left bottom right top

    seg_spinner = uispinner(seg_row);
    seg_spinner.Layout.Row = 1;
    seg_spinner.Layout.Column = 2;
    seg_spinner.Limits = [1 inf];
    seg_spinner.HorizontalAlignment = 'center';
    seg_spinner.Value = 1;
    seg_spinner.FontSize = 18;
    seg_spinner.FontWeight = 'bold';
    
    seg_button = uibutton(seg_row);
    seg_button.Layout.Row = 1;
    seg_button.Layout.Column = 1;
    seg_button.Text = 'Segments';
    seg_button.FontSize = 16;
    seg_button.FontWeight = 'bold';
    seg_button.ButtonPushedFcn = @segment_data;
    
    seg_info_label = uilabel(top_layout);
    seg_info_label.Layout.Row = 9;
    seg_info_label.Layout.Column = 1;
    seg_info_label.Text = '';
    seg_info_label.FontSize = 14;
    seg_info_label.HorizontalAlignment = 'center';
    seg_info_label.VerticalAlignment = 'top';
    setappdata(main_fig, 'seg_info_label', seg_info_label);

    % --------------- mid panel: spectrum and cwt -------------------
    mid_panel = uipanel(control_panel);
    mid_panel.Layout.Row = 2;
    mid_panel.Layout.Column = 1;
    mid_panel.Title = ' Preprocess Steps Visulization';
    mid_panel.FontSize = 16;
    % mid_panel.FontWeight = 'bold';

    mid_layout = uigridlayout(mid_panel, [4,1]);
    mid_layout.RowHeight = {20, 50, 20, 50};
    mid_layout.RowSpacing = 5;
    mid_layout.Padding = [15, 5, 15, 10]; % left bottom right top

    spectrum_title = uilabel(mid_layout);
    spectrum_title.Layout.Row = 1;
    spectrum_title.Layout.Column = 1;
    spectrum_title.Text = '1. Spectral Analysis: HB Range Detection';
    spectrum_title.FontSize = 14;
    % spectrum_title.FontWeight = 'bold';
    spectrum_title.VerticalAlignment = 'center';
    
    spectrum_btn_row = uigridlayout(mid_layout, [1,2]);
    spectrum_btn_row.Layout.Row = 2;
    spectrum_btn_row.Layout.Column = 1;
    spectrum_btn_row.ColumnWidth = {'1x','1x'};
    % spectrum_btn_row.RowHeight = {50};
    spectrum_btn_row.Padding = [5, 5, 5, 5]; % left bottom right top

    model_fit_btn = uibutton(spectrum_btn_row);
    model_fit_btn.Layout.Row = 1;
    model_fit_btn.Layout.Column = 1;
    model_fit_btn.Text = 'Detect HB Range';
    model_fit_btn.FontSize = 16;
    % model_fit_btn.FontWeight = 'bold';
    model_fit_btn.Enable = 'off';
    model_fit_btn.ButtonPushedFcn = @spectrum_model_fitting;
    
    show_spectrum_btn = uibutton(spectrum_btn_row);
    show_spectrum_btn.Layout.Row = 1;
    show_spectrum_btn.Layout.Column = 2;
    show_spectrum_btn.Text = 'Show Spectrum';
    show_spectrum_btn.FontSize = 16;
    % show_spectrum_btn.FontWeight = 'bold';
    show_spectrum_btn.Enable = 'off';
    show_spectrum_btn.ButtonPushedFcn = @spectrum_show_spectrum;
    
    setappdata(main_fig, 'spectrum_fitted', false);
    setappdata(main_fig, 'show_spectrum', false);
    setappdata(main_fig, 'spectrum_results', []);
    setappdata(main_fig, 'spectrum_BW_method', '');
    setappdata(main_fig, 'spectrum_HB', []);
    
    cwt_title = uilabel(mid_layout);
    cwt_title.Layout.Row = 3;
    cwt_title.Layout.Column = 1;
    cwt_title.Text = '2. Wavelet Analysis: HB-Filtered Processing';
    cwt_title.FontSize = 14;
    % cwt_title.FontWeight = 'bold';
    cwt_title.VerticalAlignment = 'center';
    
    cwt_btn_row = uigridlayout(mid_layout, [1,2]);
    cwt_btn_row.Layout.Row = 4;
    cwt_btn_row.Layout.Column = 1;
    cwt_btn_row.ColumnWidth = {'1x','1x'};
    % cwt_btn_row.RowHeight = {50};
    cwt_btn_row.Padding = [5, 0, 5, 5]; % left bottom right top

    cwt_orig_btn = uibutton(cwt_btn_row);
    cwt_orig_btn.Layout.Row = 1;
    cwt_orig_btn.Layout.Column = 1;
    cwt_orig_btn.Text = 'Original CWT';
    cwt_orig_btn.FontSize = 16;
    % cwt_orig_btn.FontWeight = 'bold';
    cwt_orig_btn.Enable = 'off';
    cwt_orig_btn.ButtonPushedFcn = @show_cwt_original;
    
    cwt_filt_btn = uibutton(cwt_btn_row);
    cwt_filt_btn.Layout.Row = 1;
    cwt_filt_btn.Layout.Column = 2;
    cwt_filt_btn.Text = 'Filtered CWT';
    cwt_filt_btn.FontSize = 16;
    % cwt_filt_btn.FontWeight = 'bold';
    cwt_filt_btn.Enable = 'off';
    cwt_filt_btn.ButtonPushedFcn = @show_cwt_filtered;
    
    setappdata(main_fig, 'cwt_filt_btn', cwt_filt_btn);
    setappdata(main_fig, 'cwt_orig_btn', cwt_orig_btn);

    % ------- bottom panel: DL models ---------------
    bottom_panel = uipanel(control_panel);
    bottom_panel.Layout.Row = 3;
    bottom_panel.Layout.Column = 1;
    bottom_panel.Title = ' Deep Learning Quality Assessment';
    bottom_panel.FontSize = 16;
    % bottom_panel.FontWeight = 'bold';
    
    bottom_layout = uigridlayout(bottom_panel, [2,1]);
    bottom_layout.RowHeight = {'1x', '1x'};
    bottom_layout.RowSpacing = 20;
    bottom_layout.Padding = [20 20 20 20]; % left bottom right top
    
    pretrained_btn = uibutton(bottom_layout);
    pretrained_btn.Layout.Row = 1;
    pretrained_btn.Layout.Column = 1;
    pretrained_btn.Text = 'Apply Pretrained Model';
    pretrained_btn.FontSize = 18;
    pretrained_btn.FontWeight = 'bold';
    pretrained_btn.Enable = 'off';
    pretrained_btn.ButtonPushedFcn = @(src,evt) open_pretrained_gui();
    
    function open_pretrained_gui()
        parent_dir = fileparts(data_folder_path);
        default_HB_range = getappdata(0, 'default_HB_range');
        % disable segmentation controls
        seg_spinner = getappdata(main_fig, 'seg_spinner');
        seg_button = getappdata(main_fig, 'seg_button');
        seg_spinner.Enable = 'off';
        seg_button.Enable = 'off';
        Pretrained_GUI(oxyHb_data, data_info, seg_spinner.Value, parent_dir, default_HB_range);
    end
    
    training_btn = uibutton(bottom_layout);
    training_btn.Layout.Row = 2;
    training_btn.Layout.Column = 1;
    training_btn.Text = 'Train Custom Model';
    training_btn.FontSize = 18;
    training_btn.FontWeight = 'bold';
    training_btn.Enable = 'off';
    training_btn.ButtonPushedFcn = @(src,evt) open_training_gui();
    
    function open_training_gui()
        parent_dir = fileparts(data_folder_path);
        seg_spinner = getappdata(main_fig, 'seg_spinner');
        seg_button = getappdata(main_fig, 'seg_button');
        default_HB_range = getappdata(0, 'default_HB_range');
        % disable segmentation controls
        seg_spinner.Enable = 'off';
        seg_button.Enable = 'off';
        Training_GUI(oxyHb_data, data_info, seg_spinner.Value, parent_dir, default_HB_range);
    end
    
    % store GUI data
    setappdata(main_fig, 'channels_per_page', 9);
    setappdata(main_fig, 'current_page', 1);
    setappdata(main_fig, 'subject_dropdown', subject_dropdown);
    setappdata(main_fig, 'ax_handles', ax_handles);
    setappdata(main_fig, 'subject_names', subject_names);
    setappdata(main_fig, 'subject_names_display', subject_names_display);
    setappdata(main_fig, 'info_bar', info_bar);
    setappdata(main_fig, 'plot_layout', plot_layout);
    setappdata(main_fig, 'seg_spinner', seg_spinner);
    setappdata(main_fig, 'seg_button', seg_button);
    setappdata(main_fig, 'segmented_data', []); % segmented data
    setappdata(main_fig, 'is_segmented', false); % segmented flag
    setappdata(main_fig, 'display_mode', 'oxyHb'); % current display mode
    
    % ======================= Callback Functions =======================
    function update_plot(~, ~)
        % get selected subject
        subject_names_display = getappdata(main_fig, 'subject_names_display');
        subject_names = getappdata(main_fig, 'subject_names');
        selected_display = subject_dropdown.Value;
        selected_idx = find(strcmp(subject_names_display, selected_display), 1);
        setappdata(main_fig, 'current_page', 1); % reset to page 1
        if ~isempty(selected_idx) && selected_idx <= length(oxyHb_data)
            plot_subject_data(selected_idx);
        end
    end
    
    function prev_page(~, ~)
        is_segmented = getappdata(main_fig, 'is_segmented');
        
        if is_segmented
            % segmented oxyHb
        current_page = getappdata(main_fig, 'current_page');
            max_pages = getappdata(main_fig, 'max_pages');
        if current_page > 1
            setappdata(main_fig, 'current_page', current_page - 1);
                subject_names_display = getappdata(main_fig, 'subject_names_display');
                selected_display = subject_dropdown.Value;
                selected_idx = find(strcmp(subject_names_display, selected_display), 1);
                if ~isempty(selected_idx) && selected_idx <= length(oxyHb_data)
                    plot_subject_data(selected_idx);
                end
            end
        else
            % normal oxyHb
        current_page = getappdata(main_fig, 'current_page');
        if current_page > 1
            setappdata(main_fig, 'current_page', current_page - 1);
                subject_names_display = getappdata(main_fig, 'subject_names_display');
                selected_display = subject_dropdown.Value;
                selected_idx = find(strcmp(subject_names_display, selected_display), 1);
                if ~isempty(selected_idx) && selected_idx <= length(oxyHb_data)
                    plot_subject_data(selected_idx);
                end
            end
        end
    end
    
    function next_page(~, ~)
        is_segmented = getappdata(main_fig, 'is_segmented');
        
        if is_segmented
            % segmented oxyHb
            current_page = getappdata(main_fig, 'current_page');
            subject_names_display = getappdata(main_fig, 'subject_names_display');
            selected_display = subject_dropdown.Value;
            selected_idx = find(strcmp(subject_names_display, selected_display), 1);
            max_pages = getappdata(main_fig, 'max_pages');
            if ~isempty(selected_idx) && selected_idx <= length(oxyHb_data)
                n_channels = size(oxyHb_data{selected_idx}.oxyHb, 2);
                segmented_data = getappdata(main_fig, 'segmented_data');
                n_segments = segmented_data(1,1).n_segments;
                total_segments = n_channels * n_segments;
                segments_per_page = 15;
                if current_page < max_pages
                    setappdata(main_fig, 'current_page', current_page + 1);
                    plot_subject_data(selected_idx);
                end
            end
        else
            % normal oxyHb
        current_page = getappdata(main_fig, 'current_page');
        channels_per_page = getappdata(main_fig, 'channels_per_page');
            subject_names_display = getappdata(main_fig, 'subject_names_display');
            selected_display = subject_dropdown.Value;
            selected_idx = find(strcmp(subject_names_display, selected_display), 1);
        if ~isempty(selected_idx) && selected_idx <= length(oxyHb_data)
            n_channels = size(oxyHb_data{selected_idx}.oxyHb, 2);
            max_pages = ceil(n_channels / channels_per_page);
            if current_page < max_pages
                setappdata(main_fig, 'current_page', current_page + 1);
                    plot_subject_data(selected_idx);
                end
            end
        end
    end
    
    function segment_data(~, ~)
        subject_names_display = getappdata(main_fig, 'subject_names_display');
        selected_display = subject_dropdown.Value;
        selected_idx = find(strcmp(subject_names_display, selected_display), 1);
        n_segments = seg_spinner.Value;
        if isempty(selected_idx) || selected_idx > length(oxyHb_data)
            return;
        end
        data = oxyHb_data{selected_idx};
        oxyHb = data.oxyHb;
        % clean data
        oxyHb(isnan(oxyHb)) = 0;  % NaN to 0
        oxyHb(isinf(oxyHb)) = 0;  % Inf to 0
        [data_length, n_channels] = size(oxyHb);
        segment_length = ceil(data_length / n_segments);
        segmented_data = repmat(struct('segments', [], 'n_segments', n_segments, 'segment_length', segment_length), n_channels, n_segments);
        for ch = 1:n_channels
            for seg_idx = 1:n_segments
                start_idx = (seg_idx-1) * segment_length + 1;
                end_idx = min(seg_idx * segment_length, data_length);
                oxyHb_segment = oxyHb(start_idx:end_idx, ch);
                if length(oxyHb_segment) < segment_length
                    oxyHb_segment = [oxyHb_segment; zeros(segment_length - length(oxyHb_segment), 1)];
                end
                segmented_data(ch, seg_idx).segments = oxyHb_segment;
                segmented_data(ch, seg_idx).n_segments = n_segments;
                segmented_data(ch, seg_idx).segment_length = segment_length;
            end
        end
        setappdata(main_fig, 'segmented_data', segmented_data);
        setappdata(main_fig, 'is_segmented', true);
        setappdata(main_fig, 'current_page', 1);
        setappdata(main_fig, 'display_mode', 'oxyHb');
        model_fit_btn.Enable = 'on';
        plot_subject_data(selected_idx);
        seg_info_label = getappdata(main_fig, 'seg_info_label');
        seg_info_label.Text = sprintf('Each segment: %d samples (%.1f s)', segment_length, segment_length/data_info.sampling_rate);
        cwt_orig_btn = getappdata(main_fig, 'cwt_orig_btn');
        cwt_orig_btn.Enable = 'on';
        labeling_btn.Enable = 'on';
        pretrained_btn.Enable = 'on';
        training_btn.Enable = 'on';
    end
    
    function spectrum_model_fitting(~,~)
        % fitting pop up window
        fit_win = uifigure('Name','Spectrum Fitting','Position',[400 100 800 650]);
        layout = uigridlayout(fit_win,[1,2]);
        layout.ColumnWidth = {'2.5x', '1x'};
        layout.Padding = [10 10 10 10];
        layout.ColumnSpacing = 10;
        
        % left panel with plot and text area
        left_panel = uipanel(layout);
        left_panel.Layout.Row = 1;
        left_panel.Layout.Column = 1;
        left_panel.BorderType = 'none';
        left_layout = uigridlayout(left_panel,[2,1]);
        left_layout.RowHeight = {'1.5x', '1x'};
        left_layout.RowSpacing = 10;
        left_layout.Padding = [5 5 5 5];
        
        % plot area
        ax_panel = uipanel(left_layout);
        ax_panel.Layout.Row = 1;
        ax_panel.Layout.Column = 1;
        ax_panel.BorderType = 'line';
        ax_layout = uigridlayout(ax_panel,[1,1]);
        ax_layout.RowHeight = {'1x'};
        ax_layout.ColumnWidth = {'1x'};
        ax_layout.Padding = [5 5 5 5];
        ax = uiaxes(ax_layout);
        ax.Layout.Row = 1;
        ax.Layout.Column = 1;
        ax.Toolbar.Visible = 'off';
        ax.Title.String = '';
        ax.Visible = 'off'; % hidden at start
        
        % info area
        info_area = uitextarea(left_layout,'Editable','off','FontSize',18,'Value',{'Please select a bandwidth calculating method and click Start Fitting'});
        info_area.Layout.Row = 2;
        info_area.Layout.Column = 1;
        
        % right panel with controls
        right_panel = uipanel(layout);
        right_panel.Layout.Row = 1;
        right_panel.Layout.Column = 2;
        right_panel.BorderType = 'none';
        right_layout = uigridlayout(right_panel,[4,1]);
        right_layout.RowHeight = {'1.3x', '1x', '1x', '1x'};
        right_layout.RowSpacing = 30;
        right_layout.Padding = [20 20 20 20];
        
        % method selection
        method_panel = uipanel(right_layout);
        method_panel.Layout.Row = 1;
        method_panel.Layout.Column = 1;
        method_panel.BorderType = 'none';
        method_sub_layout = uigridlayout(method_panel,[2,1]);
        method_sub_layout.RowHeight = {'1x', '1x'};
        method_sub_layout.Padding = [0 0 0 0];
        method_sub_layout.RowSpacing = 10;
        method_label = uilabel(method_sub_layout,'Text','Bandwidth Calculating Method','FontSize',16,'HorizontalAlignment','left','WordWrap','on');
        method_label.Layout.Row = 1;
        method_label.Layout.Column = 1;
        BW_methods = {'FWHM','FWQM','FW10M','10dB','20dB','all'};
        method_dd = uidropdown(method_sub_layout,'Items',BW_methods,'Value','FW10M','FontSize',16, 'FontWeight', 'bold');
        method_dd.Layout.Row = 2;
        method_dd.Layout.Column = 1;
        
        % fit button
        calc_btn = uibutton(right_layout,'Text','Start Fitting','FontSize',16, 'FontWeight', 'bold');
        calc_btn.Layout.Row = 2;
        calc_btn.Layout.Column = 1;
        
        % save button
        save_btn = uibutton(right_layout,'Text','Save HB Ranges','FontSize',16,'Enable','off');
        save_btn.Layout.Row = 3;
        save_btn.Layout.Column = 1;
        
        % close button
        close_btn = uibutton(right_layout,'Text','Close Fitting Window','FontSize',16,'ButtonPushedFcn',@(src,evt) close(fit_win));
        close_btn.Layout.Row = 4;
        close_btn.Layout.Column = 1;
        
        % set callbacks
        calc_btn.ButtonPushedFcn = @do_fitting;
        % enable filtered cwt after fitting
        cwt_filt_btn = getappdata(main_fig, 'cwt_filt_btn');
        cwt_filt_btn.Enable = 'on';
        function do_fitting(~,~)
            % disable warnings during fitting
            warning_state = warning('off', 'curvefit:fit:convergenceCriteriaMet');
            
            BW_method = method_dd.Value;
            cla(ax, 'reset');
            info_area.Value = {'Heartbeat spectral fitting in progress...'};
            drawnow;
            % get data and find best channels
            subject_names_display = getappdata(main_fig, 'subject_names_display');
            selected_display = subject_dropdown.Value;
            selected_idx = find(strcmp(subject_names_display, selected_display), 1);
            data = oxyHb_data{selected_idx};
            oxyHb = data.oxyHb;
            % clean data
            oxyHb(isnan(oxyHb)) = 0;  % NaN to 0
            oxyHb(isinf(oxyHb)) = 0;  % Inf to 0
            Sch = data.Sch;
            Lch = data.Lch;
            folder_name = data.folder_name;
            SamplingRate = data_info.sampling_rate;
            n_channels = size(oxyHb,2);
            all_ch = 1:n_channels;
            % quality filtering
            rawDataStruct.d = data.d;
            rawDataStruct.t = data.t;
            rawDataStruct.s = data.s;
            rawDataStruct.SD = data.SD;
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
            
            % if no good channels found, try lower thresholds
            if isempty(good_ch)
                info_area.Value = [info_area.Value; {'No best channels found with threshold 0.6, trying lower psp/sci thresholds...'}];
                drawnow;
                info_area.Value = info_area.Value;
                
                % try lower thresholds
                psp_threshold_fit = 0.05;  % 0.1 to 0.05
                sci_threshold_fit = 0.5;   % 0.8 to 0.5
                quality_threshold_fit = 0.6;  % reset
                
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
                
                % if still no good channels, use defaults
                if isempty(good_ch)
                    info_area.Value = [info_area.Value; {'Still no best channels found even with lower thresholds, using default heartbeat range.'}];
                    drawnow;
                    info_area.Value = info_area.Value;
                    % use default range
                    default_HB_range = getappdata(0, 'default_HB_range');
                    spectrum_HB = default_HB_range;
                    HB_lower = spectrum_HB(1);
                    HB_upper = spectrum_HB(2);
                    % skip fitting
                    return;
                else
                    info_area.Value = [info_area.Value; {sprintf('Found %d best channels with lower thresholds.', length(good_ch))}];
                    drawnow;
                    info_area.Value = info_area.Value;
                end
            end
            
            info_area.Value = {sprintf('Heartbeat spectral fitting for %d best channels...', length(good_ch))};
            drawnow;
            % call fitting function
            Heartbeat_peaks_results = fitHeartbeatSpectrum(oxyHb, SamplingRate, good_ch, false, BW_method, 'off', folder_name);
            % calc median values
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
            % pick random best channel
            rng('shuffle');
            rand_idx = good_ch(randi(length(good_ch)));
            % plot spectrum for example
            % get results for this channel
            fit_res = Heartbeat_peaks_results([Heartbeat_peaks_results.Channel]==rand_idx);
            % plot spectrum with fit
            [Pxx_oxy, f_oxy] = pwelch(oxyHb(:,rand_idx), [], [], [], SamplingRate);
            min_freq = 0.1;
            valid_freq_idx = f_oxy >= min_freq;
            f_oxy = f_oxy(valid_freq_idx);
            Pxx_oxy = Pxx_oxy(valid_freq_idx);
            SG_poly_order = 3;
            SG_framelen_percent = 0.05;
            SG_frame_len = round(length(Pxx_oxy) * SG_framelen_percent);
            if mod(SG_frame_len, 2) == 0
                SG_frame_len = SG_frame_len + 1;
            end
            psd_smooth_linear = sgolayfilt(Pxx_oxy, SG_poly_order, SG_frame_len);
            psd_smooth_linear(psd_smooth_linear < 0) = eps;
            psd = 10 * log10(psd_smooth_linear);
            aperiodic_poly_degree = 3;
            ap_coeffs = polyfit(f_oxy, psd, aperiodic_poly_degree);
            ap_fit = polyval(ap_coeffs, f_oxy);
            flat_spec = psd - ap_fit;
            heartbeat_range = [0.7, 3.0];
            idx_hb_range_logical = (f_oxy >= heartbeat_range(1) & f_oxy <= heartbeat_range(2));
            freq_hb_range = f_oxy(idx_hb_range_logical);
            flatspec_hb_range = flat_spec(idx_hb_range_logical);
            cla(ax);
            ax.Visible = 'on'; % show plot
            hold(ax,'on');
            % smoothed PSD
            plot(ax, f_oxy, psd, 'k', 'LineWidth', 1.5, 'DisplayName', 'Smoothed PSD');
            % aperiodic fit
            plot(ax, f_oxy, ap_fit, 'b--', 'LineWidth', 2, 'HandleVisibility', 'off');
            % gaussian fit
            if ~isempty(fit_res) && ~isempty(fit_res.CF) && ~isnan(fit_res.CF)
                CF = fit_res.CF;
                Power = fit_res.Power;
                BW_FWHM = fit_res.BW_FWHM;
                BW_FWQM = fit_res.BW_FWQM;
                BW_FW10M = fit_res.BW_FW10M;
                BW_10dB = fit_res.BW_10dB;
                BW_20dB = fit_res.BW_20dB;
                c1 = BW_FWHM / (2 * sqrt(log(2)));
                gauss_fit = zeros(size(f_oxy));
                gauss_fit(idx_hb_range_logical) = Power * exp(-((freq_hb_range - CF) ./ c1).^2);
                % fill area
                y_limits = get(ax,'YLim');
                y_shade_top = ones(size(freq_hb_range)) * y_limits(2);
                y_shade_bottom = ones(size(freq_hb_range)) * y_limits(1);
                h_fill = fill(ax, [freq_hb_range; flipud(freq_hb_range)], ...
                    [y_shade_top; flipud(y_shade_bottom)], ...
                    [0.5 1 0.5], 'FaceAlpha', 0.4, 'EdgeColor', 'none', 'HandleVisibility', 'off');
                uistack(h_fill, 'bottom');
                % full model
                plot(ax, f_oxy, ap_fit + gauss_fit, 'r', 'LineWidth', 2, 'DisplayName', 'Fitting Model');
                [~, cf_idx] = min(abs(f_oxy - CF));
                peak_y = ap_fit(cf_idx) + Power;
                gauss_y_min = ap_fit(cf_idx);
                gauss_y_max = peak_y;
                % CF line
                plot(ax, [CF, CF], [gauss_y_min, gauss_y_max], 'Color', [0 0.5 0 0.5], 'LineWidth', 2, 'HandleVisibility', 'off');
                text(ax, CF - BW_FWHM, gauss_y_min - (gauss_y_max - gauss_y_min)*0.3, sprintf('CF: %.2f Hz', CF), 'Color', [0 0.5 0], 'FontSize', 12, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                % FWHM line
                fwhm_y = ap_fit(cf_idx) + Power/2;
                plot(ax, [CF-BW_FWHM/2, CF+BW_FWHM/2], [fwhm_y, fwhm_y], 'Color', [0 0.5 0 0.5], 'LineWidth', 2, 'DisplayName', sprintf('FWHM (%.2f Hz)', BW_FWHM));
                text(ax, CF + BW_FWHM/2, fwhm_y, sprintf('FWHM: %.2f Hz', BW_FWHM), 'Color', [0 0.5 0], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                % other bandwidth methods
                switch BW_method
                    case 'FWQM'
                        fwqm_y = ap_fit(cf_idx) + Power/4;
                        plot(ax, [CF-BW_FWQM/2, CF+BW_FWQM/2], [fwqm_y, fwqm_y], 'Color', [0 0 1 0.5], 'LineWidth', 2, 'DisplayName', sprintf('FWQM (%.2f Hz)', BW_FWQM));
                        text(ax, CF + BW_FWQM/2, fwqm_y, sprintf('FWQM: %.2f Hz', BW_FWQM), 'Color', [0 0 1], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                    case 'FW10M'
                        fw10m_y = ap_fit(cf_idx) + Power/10;
                        plot(ax, [CF-BW_FW10M/2, CF+BW_FW10M/2], [fw10m_y, fw10m_y], 'Color', [1 0.5 0 0.5], 'LineWidth', 2, 'DisplayName', sprintf('FW10M (%.2f Hz)', BW_FW10M));
                        text(ax, CF + BW_FW10M/2, fw10m_y, sprintf('FW10M: %.2f Hz', BW_FW10M), 'Color', [1 0.5 0], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                    case '10dB'
                        bw_10db_y = ap_fit(cf_idx) + Power - 10;
                        plot(ax, [CF-BW_10dB/2, CF+BW_10dB/2], [bw_10db_y, bw_10db_y], 'Color', [0.5 0 0.5 0.5], 'LineWidth', 2, 'DisplayName', sprintf('-10dB (%.2f Hz)', BW_10dB));
                        text(ax, CF + BW_10dB/2, bw_10db_y, sprintf('-10dB: %.2f Hz', BW_10dB), 'Color', [0.5 0 0.5], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                        bw_20db_y = ap_fit(cf_idx) + Power - 20;
                        plot(ax, [CF-BW_20dB/2, CF+BW_20dB/2], [bw_20db_y, bw_20db_y], 'Color', [0 0.5 0.5 0.5], 'LineWidth', 2, 'DisplayName', sprintf('-20dB (%.2f Hz)', BW_20dB));
                        text(ax, CF + BW_20dB/2, bw_20db_y, sprintf('-20dB: %.2f Hz', BW_20dB), 'Color', [0 0.5 0.5], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                    case 'all'
                        fwqm_y = ap_fit(cf_idx) + Power/4;
                        plot(ax, [CF-BW_FWQM/2, CF+BW_FWQM/2], [fwqm_y, fwqm_y], 'Color', [0 0 1 0.5], 'LineWidth', 2, 'DisplayName', sprintf('FWQM (%.2f Hz)', BW_FWQM));
                        text(ax, CF + BW_FWQM/2, fwqm_y, sprintf('FWQM: %.2f Hz', BW_FWQM), 'Color', [0 0 1], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                        fw10m_y = ap_fit(cf_idx) + Power/10;
                        plot(ax, [CF-BW_FW10M/2, CF+BW_FW10M/2], [fw10m_y, fw10m_y], 'Color', [1 0.5 0 0.5], 'LineWidth', 2, 'DisplayName', sprintf('FW10M (%.2f Hz)', BW_FW10M));
                        text(ax, CF + BW_FW10M/2, fw10m_y, sprintf('FW10M: %.2f Hz', BW_FW10M), 'Color', [1 0.5 0], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                        bw_10db_y = ap_fit(cf_idx) + Power - 10;
                        plot(ax, [CF-BW_10dB/2, CF+BW_10dB/2], [bw_10db_y, bw_10db_y], 'Color', [0.5 0 0.5 0.5], 'LineWidth', 2, 'DisplayName', sprintf('-10dB (%.2f Hz)', BW_10dB));
                        text(ax, CF + BW_10dB/2, bw_10db_y, sprintf('-10dB: %.2f Hz', BW_10dB), 'Color', [0.5 0 0.5], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                        bw_20db_y = ap_fit(cf_idx) + Power - 20;
                        plot(ax, [CF-BW_20dB/2, CF+BW_20dB/2], [bw_20db_y, bw_20db_y], 'Color', [0 0.5 0.5 0.5], 'LineWidth', 2, 'DisplayName', sprintf('-20dB (%.2f Hz)', BW_20dB));
                        text(ax, CF + BW_20dB/2, bw_20db_y, sprintf('-20dB: %.2f Hz', BW_20dB), 'Color', [0 0.5 0.5], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                end
            end
            legend(ax,'show','Location','northeast');
            xlabel(ax,'Frequency (Hz)'); ylabel(ax,'Power (dB/Hz)');
            title(ax,sprintf('[Sub%02d %s] Ch %02d : Heartbeat Spectral Fit', selected_idx, folder_name, rand_idx),'FontWeight','bold','FontSize',16,'Interpreter','none');
            grid(ax,'on');
            xlim(ax,[min_freq, max(f_oxy)]);
            ylim(ax,'auto');
            hold(ax,'off');
            % show results
            info_area.Value = [{'Fitting completed.'};...
                {'A random best channel is shown as an example.'};...
                {''};...
                {sprintf('For subject %s, Heartbeat range: ', folder_name)};...
                {sprintf('Median CF: %.3f Hz', CF_median)};...
                {sprintf('Median BW (%s): %.3f Hz', BW_method_disp, BW_median)};...
                {sprintf('Upper: %.3f Hz', HB_upper)};...
                {sprintf('Lower: %.3f Hz', HB_lower)};...
                {''};...
                {sprintf('Click "Save HB Ranges" to save the results for all subjects.')}];
            % enable buttons
            save_btn.Enable = 'on';
            close_btn.Visible = 'on';
            
            % set save callback
            save_btn.ButtonPushedFcn = @(src,evt) save_heartbeat_range();
            
            % store results
            setappdata(main_fig,'spectrum_fitted',true);
            setappdata(main_fig,'spectrum_results',Heartbeat_peaks_results);
            setappdata(main_fig,'spectrum_BW_method',BW_method);
            setappdata(main_fig,'spectrum_HB',[HB_lower,HB_upper]);
            show_spectrum_btn.Enable = 'on';
            
            % save all subjects HB ranges
            function save_heartbeat_range()
                try
                    info_area.Value = {'Starting analysis for all subjects...'};
                    drawnow;
                    
                    % init storage
                    all_heartbeat_ranges = struct();
                    n_subs = length(oxyHb_data);
                    
                    % loop through all subjects
                    for sub_idx = 1:n_subs
                        current_subject = oxyHb_data{sub_idx};
                        folder_name = current_subject.folder_name;
                        
                        info_area.Value = [info_area.Value; ...
                            {sprintf('Analyzing subject %d/%d: %s', sub_idx, n_subs, folder_name)}];
                        drawnow;
                        
                        % spectrum fitting for current sub
                        data = current_subject;
                        oxyHb_sub = data.oxyHb;
                        oxyHb_sub(isnan(oxyHb_sub)) = 0;
                        oxyHb_sub(isinf(oxyHb_sub)) = 0;
                        
                        SamplingRate = data_info.sampling_rate;
                        n_channels = size(oxyHb_sub, 2);
                        all_ch = 1:n_channels;
                        Sch = data.Sch;
                        
                        % quality filtering
                        rawDataStruct.d = data.d;
                        rawDataStruct.t = data.t;
                        rawDataStruct.s = data.s;
                        rawDataStruct.SD = data.SD;
                        bpFmin = 0.5; bpFmax = 3;
                        windowSec = 5; windowOverlap = 0;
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
                            % Safety check: ensure bad_links indices don't exceed range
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
                        
                        % try lower thresholds
                        if isempty(good_ch)
                            psp_threshold_fit = 0.06;  % 0.1 to 0.06
                            sci_threshold_fit = 0.6;   % 0.8 to 0.6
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
                            % safety check
                            badCh_indices = badCh_indices(badCh_indices <= n_channels);
                            goodCh_indices = true(1, n_channels);
                            goodCh_indices(badCh_indices) = false;
                            good_ch = all_ch(goodCh_indices == 1);
                            good_ch = setdiff(good_ch, Sch);
                        end
                        
                        % fitting or use default
                        if ~isempty(good_ch)
                            try
                                % use selected method
                                Heartbeat_peaks_results = fitHeartbeatSpectrum(oxyHb_sub, SamplingRate, good_ch, false, BW_method, 'off', folder_name);
                                
                                if ~isempty(Heartbeat_peaks_results)
                                    CF_values = [Heartbeat_peaks_results.CF];
                                    if strcmp(BW_method, 'all')
                                        BW_method_disp = 'FW10M';
                                    else
                                        BW_method_disp = BW_method;
                                    end
                                    BW_values = [Heartbeat_peaks_results.(['BW_' BW_method_disp])];
                                    CF_median_sub = median(CF_values);
                                    BW_median_sub = median(BW_values);
                                    HB_upper_sub = CF_median_sub + BW_median_sub/2;
                                    HB_lower_sub = CF_median_sub - BW_median_sub/2;
                                    
                                    % save subject results
                                    safe_sub_name = ['Sub_', folder_name];
                                    all_heartbeat_ranges.(safe_sub_name) = struct(...
                                        'subject_name', folder_name, ...
                                        'HB_lower', HB_lower_sub, ...
                                        'HB_upper', HB_upper_sub, ...
                                        'CF_median', CF_median_sub, ...
                                        'BW_median', BW_median_sub, ...
                                        'BW_method', BW_method_disp, ...
                                        'best_channels', good_ch, ...
                                        'n_best_channels', length(good_ch), ...
                                        'status', 'fitted');
                                        
                                    info_area.Value = [info_area.Value; ...
                                        {sprintf('  → HB range: %.2f-%.2f Hz (CF: %.2f, BW: %.2f)', ...
                                        HB_lower_sub, HB_upper_sub, CF_median_sub, BW_median_sub)}];
                                else
                                    error('fitHeartbeatSpectrum failed');
                                end
                            catch
                                % use defaults
                                default_HB_range = getappdata(0, 'default_HB_range');
                                safe_sub_name = ['Sub_', folder_name];
                                all_heartbeat_ranges.(safe_sub_name) = struct(...
                                    'subject_name', folder_name, ...
                                    'HB_lower', default_HB_range(1), ...
                                    'HB_upper', default_HB_range(2), ...
                                    'CF_median', mean(default_HB_range), ...
                                    'BW_median', diff(default_HB_range), ...
                                    'BW_method', 'default', ...
                                    'best_channels', [], ...
                                    'n_best_channels', 0, ...
                                    'status', 'default');
                                    
                                info_area.Value = [info_area.Value; ...
                                    {sprintf('  → Using default range: %.2f-%.2f Hz (no best channels)', ...
                                    default_HB_range(1), default_HB_range(2))}];
                            end
                        else
                            % use defaults
                            default_HB_range = getappdata(0, 'default_HB_range');
                            safe_sub_name = ['Sub_', folder_name];
                            all_heartbeat_ranges.(safe_sub_name) = struct(...
                                'subject_name', folder_name, ...
                                'HB_lower', default_HB_range(1), ...
                                'HB_upper', default_HB_range(2), ...
                                'CF_median', mean(default_HB_range), ...
                                'BW_median', diff(default_HB_range), ...
                                'BW_method', 'default', ...
                                'best_channels', [], ...
                                'n_best_channels', 0, ...
                                'status', 'default');
                                
                            info_area.Value = [info_area.Value; ...
                                {sprintf('  → Using default range: %.2f-%.2f Hz (no best channels)', ...
                                default_HB_range(1), default_HB_range(2))}];
                        end
                        drawnow;
                    end
                    
                    % save to file
                    parent_dir = fileparts(data_folder_path);
                    timestamp = datestr(now, 'yyyymmdd_HHMMSS');
                    save_file = fullfile(parent_dir, sprintf('all_heartbeat_ranges_%s.mat', timestamp));
                    
                    % add metadata
                     metadata = struct();
                     metadata.n_subjects = n_subs;
                     metadata.BW_method = BW_method;  % user selected method
                     metadata.timestamp = datestr(now, 'yyyy-mm-dd HH:MM:SS');
                     metadata.sampling_rate = data_info.sampling_rate;
                    
                    save(save_file, 'all_heartbeat_ranges', 'metadata');
                    
                    % update info
                    info_area.Value = [info_area.Value; {''};...
                        {'===== Analysis completed for all subjects! ====='};...
                        {sprintf('Saved to: %s', save_file)};...
                        {sprintf('Total subjects analyzed: %d', n_subs)}];
                    
                    % update button temporarily
                    save_btn.Text = 'Saved!';
                    save_btn.Enable = 'off';
                    pause(1);
                    if isvalid(save_btn)
                        save_btn.Text = 'Save All HB Ranges';
                        save_btn.Enable = 'on';
                    end
                    
                catch ME
                    % error handling
                    info_area.Value = [info_area.Value; {''};...
                        {sprintf('Save failed: %s', ME.message)}];
                    fprintf('Error in save_heartbeat_range: %s\n', getReport(ME, 'extended'));
                end
            end
            
            % restore warnings
            warning(warning_state);
        end
        

    end
    
    function spectrum_show_spectrum(~,~)
        setappdata(main_fig, 'display_mode', 'spectrum');
        subject_names_display = getappdata(main_fig, 'subject_names_display');
        selected_display = subject_dropdown.Value;
        selected_idx = find(strcmp(subject_names_display, selected_display), 1);
        plot_subject_data(selected_idx);
    end
    
    function plot_subject_data(subject_idx)
        if subject_idx > length(oxyHb_data)
            return;
        end
        data = oxyHb_data{subject_idx};
        oxyHb = data.oxyHb;
        % clean data
        oxyHb(isnan(oxyHb)) = 0;  % NaN to 0
        oxyHb(isinf(oxyHb)) = 0;  % Inf to 0
        Sch = data.Sch;
        Lch = data.Lch;
        folder_name = data.folder_name;
        n_channels = size(oxyHb, 2);
        current_page = getappdata(main_fig, 'current_page');
        info_bar = getappdata(main_fig, 'info_bar');
        plot_layout = getappdata(main_fig, 'plot_layout');
        is_segmented = getappdata(main_fig, 'is_segmented');
        display_mode = getappdata(main_fig, 'display_mode');
        names = getappdata(main_fig, 'subject_names_display');
        if is_segmented
            segmented_data = getappdata(main_fig, 'segmented_data');
            n_segments = segmented_data(1,1).n_segments;
            n_channels = size(segmented_data,1);
            row_list = [];
            for ch = 1:n_channels
                n_full_rows = floor(n_segments/3);
                for r = 1:n_full_rows
                    seg_start = (r-1)*3+1; % 3 segments per row
                    seg_end = r*3;
                    row_list(end+1).ch = ch;
                    row_list(end).segs = seg_start:seg_end;
                end
                if mod(n_segments,3) > 0 % if not full row
                    seg_start = n_full_rows*3+1; % start from the next row (each row is from same channel)
                    seg_end = n_segments;
                    row_list(end+1).ch = ch;
                    row_list(end).segs = seg_start:seg_end;
                end
            end
            rows_per_page = 5; % 5 rows per page
            total_rows = numel(row_list);
            max_pages = ceil(total_rows/rows_per_page);
            setappdata(main_fig, 'max_pages', max_pages);
            current_page = getappdata(main_fig, 'current_page');
            if current_page > max_pages, current_page = max_pages; end
            if current_page < 1, current_page = 1; end
            setappdata(main_fig, 'current_page', current_page);
            start_row = (current_page-1)*rows_per_page + 1;
            end_row = min(current_page*rows_per_page, total_rows);
            n_rows = 5; n_cols = 3;
            try
                plot_layout.GridSize = [n_rows, n_cols]; % 5 rows, 3 cols
            catch
                delete(plot_layout.Children);
            end
            delete(plot_layout.Children);
            ax_handles = gobjects(n_rows*n_cols,1);
            % create axes
            for ax_idx = 1:n_rows*n_cols
                ax_handles(ax_idx) = uiaxes(plot_layout);
                ax_handles(ax_idx).FontSize = 10;
                ax_handles(ax_idx).Box = 'on';
                cla(ax_handles(ax_idx));
                ax_handles(ax_idx).Visible = 'off';
            end
            % fill each axis
            for row_idx = 1:n_rows
                row_list_idx = start_row + row_idx - 1;
                if row_list_idx > end_row
                    for col = 1:n_cols
                        ax_idx = (row_idx-1)*n_cols + col;
                        cla(ax_handles(ax_idx));
                        ax_handles(ax_idx).Visible = 'off';
                    end
                    continue;
                end
                row = row_list(row_list_idx);
                ch = row.ch;
                segs = row.segs;
                for col = 1:n_cols
                    ax_idx = (row_idx-1)*n_cols + col;
                    if col <= length(segs) && ch <= size(segmented_data,1) && segs(col) <= size(segmented_data,2) && ~isempty(segmented_data(ch, segs(col)).segments)
                        segment_data = segmented_data(ch, segs(col)).segments;
                        % display spectrum mode (for each segment)，with HB range shaded
                        if strcmp(display_mode, 'spectrum')
                            spectrum_HB = getappdata(main_fig,'spectrum_HB');
                            if isempty(spectrum_HB)
                                uialert(main_fig, 'Please fit the spectrum first (Model Fitting) before saving images!', 'Error');
                                return;
                            end
                            [Pxx, f] = pwelch(segment_data, [], [], [], data_info.sampling_rate);
                            if ismember(ch, Sch)
                                color = 'r'; ch_type = 'Short';
                            else
                                color = 'b'; ch_type = 'Long';
                            end
                            plot(ax_handles(ax_idx), f, 10*log10(Pxx), 'Color', [217,83,25]/255, 'LineWidth', 1.5);
                            xlim(ax_handles(ax_idx), [min(f), max(f)]);
                            % robust Y limits to avoid extreme values dominating
                            ydB = 10*log10(Pxx);
                            mask = isfinite(ydB);
                            if any(mask)
                                ylo = prctile(ydB(mask), 1);
                                yhi = prctile(ydB(mask), 99);
                                if ~(isfinite(ylo) && isfinite(yhi) && yhi > ylo)
                                    ylo = min(ydB(mask));
                                    yhi = max(ydB(mask));
                                end
                                pad = 0.05 * max(1, (yhi - ylo));
                                ylim(ax_handles(ax_idx), [ylo - pad, yhi + pad]);
                            else
                                ylim(ax_handles(ax_idx), 'auto');
                            end
                            hold(ax_handles(ax_idx),'on');
                            y_limits = get(ax_handles(ax_idx),'YLim');
                            y_range = y_limits(2) - y_limits(1);
                            y_extended = [y_limits(1) - y_range*0.5, y_limits(2) + y_range*0.5];
                            x_shade = linspace(spectrum_HB(1), spectrum_HB(2), 100);
                            y_shade_top = ones(size(x_shade)) * y_extended(2);
                            y_shade_bottom = ones(size(x_shade)) * y_extended(1);
                            h_fill = fill(ax_handles(ax_idx), [x_shade, fliplr(x_shade)], [y_shade_top, fliplr(y_shade_bottom)], [200,255,200]/255, 'FaceAlpha', 0.3, 'EdgeColor', 'none');
                            uistack(h_fill, 'bottom');
                            hold(ax_handles(ax_idx),'off');
                            title(ax_handles(ax_idx), sprintf('Ch %d (%s) - Seg %d', ch, ch_type, segs(col)), 'FontSize', 12);
                            xlabel(ax_handles(ax_idx), 'Frequency (Hz)', 'FontSize', 10);
                            ylabel(ax_handles(ax_idx), 'Power (dB)', 'FontSize', 10);
                            grid(ax_handles(ax_idx), 'on');
                            ax_handles(ax_idx).Visible = 'on';

                            % display scalogram mode (for each segment), original or filtered
                        elseif strcmp(display_mode, 'cwt_original') || strcmp(display_mode, 'cwt_filtered')
                            sampling_rate = data_info.sampling_rate;
                            
                            % select data by mode
                            if strcmp(display_mode, 'cwt_filtered')
                                spectrum_HB = getappdata(main_fig, 'spectrum_HB');
                                if isempty(spectrum_HB)
                                    uialert(main_fig, 'Please fit the spectrum first (Model Fitting) before saving images!', 'Error');
                                    return;
                                end
                                
                                CF = mean(spectrum_HB); BW = diff(spectrum_HB);
                                bpFmin = CF - BW/2; bpFmax = CF + BW/2;
                                t = (0:length(segment_data)-1)/sampling_rate;
                                cwt_data = hmrBandpassFilt(segment_data, t, bpFmin, bpFmax);
                            else
                                cwt_data = segment_data;
                            end
                            
                            % calc CWT
                            fb = cwtfilterbank('SignalLength', length(cwt_data), 'SamplingFrequency', sampling_rate, 'VoicesPerOctave', 32);
                            [cfs, frq] = cwt(cwt_data, FilterBank = fb);
                            scalogram = abs(cfs);
                            
                            % plot scalogram
                            imagesc(ax_handles(ax_idx), scalogram);
                            colormap(ax_handles(ax_idx), jet);
                            axis(ax_handles(ax_idx), 'off');
                            ax_handles(ax_idx).Box = 'off';
                            ax_handles(ax_idx).Color = 'none';
                            ax_handles(ax_idx).XColor = 'none';
                            ax_handles(ax_idx).YColor = 'none';
                            if ismember(ch, Sch)
                                ch_type = 'Short';
                            else
                                ch_type = 'Long';
                            end
                            title(ax_handles(ax_idx), sprintf('Ch %d (%s) - Seg %d', ch, ch_type, segs(col)), 'FontSize', 12);
                            ax_handles(ax_idx).Visible = 'on';
                        else % oxyHb data (not segmented, original data)
                            if ismember(ch, Sch)
                                color = 'r'; line_style = '--'; ch_type = 'Short';
                            else
                                color = 'b'; line_style = '-'; ch_type = 'Long';
                            end
                            plot(ax_handles(ax_idx), segment_data, 'Color', [217,83,25]/255, 'LineStyle', line_style, 'LineWidth', 1.5);
                            xlim(ax_handles(ax_idx), [1, length(segment_data)]);
                            % robust Y limits
                            ysig = segment_data;
                            mask = isfinite(ysig);
                            if any(mask)
                                ylo = prctile(ysig(mask), 1);
                                yhi = prctile(ysig(mask), 99);
                                if ~(isfinite(ylo) && isfinite(yhi) && yhi > ylo)
                                    ylo = min(ysig(mask));
                                    yhi = max(ysig(mask));
                                end
                                delta = yhi - ylo;
                                if ~(isfinite(delta) && delta > 0)
                                    ylim(ax_handles(ax_idx), 'auto');
                                else
                                    pad = 0.1 * delta;
                                    ylim(ax_handles(ax_idx), [ylo - pad, yhi + pad]);
                                end
                            else
                                ylim(ax_handles(ax_idx), 'auto');
                            end
                            title(ax_handles(ax_idx), sprintf('Ch %d - Seg %d (%s)', ch, segs(col), ch_type), 'FontSize', 12);
                            xlabel(ax_handles(ax_idx), 'Time (samples)', 'FontSize', 10);
                            ylabel(ax_handles(ax_idx), 'oxyHb (μM)', 'FontSize', 10);
                            grid(ax_handles(ax_idx), 'on');
                            ax_handles(ax_idx).Visible = 'on';
                        end
                    else
                        cla(ax_handles(ax_idx));
                        ax_handles(ax_idx).Visible = 'off';
                    end
                end
            end
            % update info bar (top title)
            switch display_mode
                case 'spectrum'
                    info_bar.Text = sprintf('Subject %s - Segmented Spectrum - Page %d/%d', ...
                        names{subject_idx}, current_page, max_pages);
                case 'cwt_original'
                    info_bar.Text = sprintf('Subject %s - Original CWT - Page %d/%d', ...
                        names{subject_idx}, current_page, max_pages);
                case 'cwt_filtered'
                    info_bar.Text = sprintf('Subject %s - Filtered CWT - Page %d/%d', ...
                        names{subject_idx}, current_page, max_pages);
                otherwise % oxyHb data
                    info_bar.Text = sprintf('Subject %s - Segmented oxyHb - Page %d/%d', ...
                        names{subject_idx}, current_page, max_pages);
            end
            setappdata(main_fig, 'ax_handles', ax_handles);
        else
            % original data mode (3x3)
            channels_per_page = 9;
            n_rows = 3; n_cols = 3;
            ax_handles = getappdata(main_fig, 'ax_handles');
            % update nav buttons
            prev_button = getappdata(main_fig, 'prev_button');
            next_button = getappdata(main_fig, 'next_button');
            prev_button.Text = '← Prev Page';
            next_button.Text = 'Next Page →';
            start_ch = (current_page - 1) * channels_per_page + 1;
            end_ch = min(current_page * channels_per_page, n_channels);
            channels_to_plot = start_ch:end_ch;
            % reset to 3x3 grid
            try
                plot_layout.GridSize = [n_rows, n_cols];
            catch
                delete(plot_layout.Children);
            end
            delete(plot_layout.Children);
            % create 9 axes
            ax_handles = gobjects(9, 1);
            for i = 1:9
                ax_handles(i) = uiaxes(plot_layout);
                ax_handles(i).FontSize = 12;
                ax_handles(i).Box = 'on';
                cla(ax_handles(i));
                ax_handles(i).Visible = 'off';
            end
            % update info bar (top title)
            info_bar.Text = sprintf('Subject %s - OxyHb - Page %d/%d (Ch %d-%d)', ...
                names{subject_idx}, current_page, ceil(n_channels/channels_per_page), start_ch, end_ch);
            % plot channels
        for i = 1:length(channels_to_plot)
            ch = channels_to_plot(i);
            if ismember(ch, Sch)
                color = 'r'; line_style = '--'; ch_type = 'Short';
            else
                color = 'b'; line_style = '-'; ch_type = 'Long';
            end
            plot(ax_handles(i), oxyHb(:, ch), 'Color', [217,83,25]/255, 'LineStyle', line_style, 'LineWidth', 1.5);
            xlim(ax_handles(i), [1, length(oxyHb(:, ch))]);
            % robust Y limits
            yfull = oxyHb(:, ch);
            mask = isfinite(yfull);
            if any(mask)
                ylo = prctile(yfull(mask), 1);
                yhi = prctile(yfull(mask), 99);
                if ~(isfinite(ylo) && isfinite(yhi) && yhi > ylo)
                    ylo = min(yfull(mask));
                    yhi = max(yfull(mask));
                end
                delta = yhi - ylo;
                if ~(isfinite(delta) && delta > 0)
                    ylim(ax_handles(i), 'auto');
                else
                    pad = 0.1 * delta;
                    ylim(ax_handles(i), [ylo - pad, yhi + pad]);
                end
            else
                ylim(ax_handles(i), 'auto');
            end
            title(ax_handles(i), sprintf('Ch %d (%s)', ch, ch_type), 'FontSize', 14);
            xlabel(ax_handles(i), 'Time (samples)', 'FontSize', 12);
            ylabel(ax_handles(i), 'oxyHb (μM)', 'FontSize', 12);
            grid(ax_handles(i), 'on');
            ax_handles(i).Visible = 'on';
        end
            setappdata(main_fig, 'ax_handles', ax_handles);
        end
    end

    function show_cwt_original(~,~)
        setappdata(main_fig, 'display_mode', 'cwt_original');
        subject_names_display = getappdata(main_fig, 'subject_names_display');
        selected_display = subject_dropdown.Value;
        selected_idx = find(strcmp(subject_names_display, selected_display), 1);
        plot_subject_data(selected_idx);
    end

    function show_cwt_filtered(~,~)
        setappdata(main_fig, 'display_mode', 'cwt_filtered');
        subject_names_display = getappdata(main_fig, 'subject_names_display');
        selected_display = subject_dropdown.Value;
        selected_idx = find(strcmp(subject_names_display, selected_display), 1);
        plot_subject_data(selected_idx);
    end

    % ========== initialize display (first subject first page) ========= 
    update_plot();
end 