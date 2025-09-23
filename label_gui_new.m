function label_gui_new()
    % ================== Initialization ====================
    % get labeling image folder
    data_folder_path = getappdata(0, 'data_folder_path_global');
    if isempty(data_folder_path)
        uialert(uifigure, 'No data folder path found from main GUI!', 'Error');
        return;
    end
    root_dir = fullfile(fileparts(data_folder_path), 'Data_image_for_labeling');
    sub_dirs = dir(fullfile(root_dir, 'Sub_*'));
    sub_dirs = sub_dirs([sub_dirs.isdir]);
    names = {sub_dirs.name};
    names_sorted = natsortfiles(names);
    [~, sort_idx] = ismember(names_sorted, names);
    sub_dirs = sub_dirs(sort_idx);
    n_Sub = numel(sub_dirs);
    if n_Sub == 0
        uialert(uifigure, 'No subject folders found!', 'Error');
        return;
    end
    subject_names = {sub_dirs.name};
    % get channel and segment number from the first sub
    first_sub = sub_dirs(1).name;
    spectrum_dir = fullfile(root_dir, first_sub, 'Spectrum_image');
    spec_imgs = dir(fullfile(spectrum_dir, '*.jpg'));
    tokens = regexp({spec_imgs.name}, 'Ch_(\d+)_Seg_(\d+)\.jpg', 'tokens');
    ch_list = cellfun(@(t) str2double(t{1}{1}), tokens);
    seg_list = cellfun(@(t) str2double(t{1}{2}), tokens);
    n_Ch = max(ch_list);
    n_Seg = max(seg_list);
    % ============ get Sch ============
    % get Sch if exist
    Sch = [];
    if isappdata(0, 'Sch_global')
        Sch = getappdata(0, 'Sch_global');
    else
        % default empty if Sch not exist
        Sch = [];
    end
    % ================== Data Initialization ====================
    % init data struct
    data = struct();
    data.current_subject = 1;
    data.current_channel = 1;
    data.current_segment = 1;
    data.labels = containers.Map('KeyType', 'char', 'ValueType', 'any');
    data.subjects = subject_names;
    % ================== UI Construction ====================
    % build UI
    fig = uifigure('Name', 'Labeling Tool', 'Position', [50 50 1400 780]);
    main_layout = uigridlayout(fig, [2, 2]);
    main_layout.ColumnWidth = {'1x', 500};
    main_layout.RowHeight = {'1x', 20};
    main_layout.Padding = [10, 10, 10, 10];
    main_layout.ColumnSpacing = 10;
    main_layout.RowSpacing = 5;
    % Status bar
    status_container = uipanel(main_layout);
    status_container.Layout.Row = 2;
    status_container.Layout.Column = [1, 2];
    status_container.BorderType = 'none';
    status_container.BackgroundColor = [0.95 0.95 0.95];
    status_bar = uilabel(status_container);
    status_bar.Text = 'Ready for labeling...';
    status_bar.FontSize = 15;
    status_bar.FontWeight = 'bold';
    status_bar.HorizontalAlignment = 'right';
    status_bar.BackgroundColor = [0.95 0.95 0.95];
    status_bar.FontColor = [0.5 0.5 0.5];
    status_bar.Position = [0, 0, status_container.Position(3)+1100, 20];
    % left panel
    left_panel = uipanel(main_layout);
    left_panel.Layout.Row = 1;
    left_panel.Layout.Column = 1;
    left_panel.Title = '';
    display_layout = uigridlayout(left_panel, [3 1]);
    display_layout.RowHeight = {40, '1x', 120};
    display_layout.Padding = [5 5 5 5];
    status_label = uilabel(display_layout);
    status_label.Layout.Row = 1;
    status_label.Layout.Column = 1;
    status_label.FontSize = 18;
    status_label.HorizontalAlignment = 'left';
    image_layout = uigridlayout(display_layout, [1 2]);
    image_layout.Layout.Row = 2;
    image_layout.Padding = [5 5 5 5];
    image_layout.ColumnSpacing = 10;
    image_layout.ColumnWidth = {'1x', '1x'};
    spectrum_ax = uiaxes(image_layout);
    spectrum_ax.Layout.Row = 1;
    spectrum_ax.Layout.Column = 1;
    title(spectrum_ax, 'Spectrum', 'FontSize', 18);
    cwt_ax = uiaxes(image_layout);
    cwt_ax.Layout.Row = 1;
    cwt_ax.Layout.Column = 2;
    title(cwt_ax, 'CWT', 'FontSize', 18);
    button_layout = uigridlayout(display_layout, [1 4]);
    button_layout.Layout.Row = 3;
    button_layout.Padding = [10 10 10 30];
    button_layout.ColumnSpacing = 20;
    button_layout.ColumnWidth = {'1x', '1x', '1x', '1x'};
    prev_button = uibutton(button_layout, 'Text', 'Previous (←)', ...
        'ButtonPushedFcn', @(btn,event) buttonPushed(btn, @prevButtonPushed, [0.8 0.8 0.8]), 'FontSize', 18);
    prev_button.Layout.Row = 1;
    prev_button.Layout.Column = 1;
    good_button = uibutton(button_layout, 'Text', 'High (H)', ...
        'ButtonPushedFcn', @(btn,event) buttonPushed(btn, @() labelButtonPushed(0), [0.6 0.9 0.6]), 'FontSize', 24, 'FontWeight', 'bold');
    good_button.Layout.Row = 1;
    good_button.Layout.Column = 2;
    bad_button = uibutton(button_layout, 'Text', 'Low (L)', ...
        'ButtonPushedFcn', @(btn,event) buttonPushed(btn, @() labelButtonPushed(1), [0.9 0.6 0.6]), 'FontSize', 24, 'FontWeight', 'bold');
    bad_button.Layout.Row = 1;
    bad_button.Layout.Column = 3;
    next_button = uibutton(button_layout, 'Text', 'Next (→)', ...
        'ButtonPushedFcn', @(btn,event) buttonPushed(btn, @nextButtonPushed, [0.8 0.8 0.8]), 'FontSize', 18);
    next_button.Layout.Row = 1;
    next_button.Layout.Column = 4;
    % Right control panel
    right_panel = uipanel(main_layout);
    right_panel.Layout.Row = 1;
    right_panel.Layout.Column = 2;
    right_panel.Title = '';
    right_layout = uigridlayout(right_panel, [8 1]);
    right_layout.RowHeight = {30, 40, 30, 300, 30, 160, 'fit'};
    right_layout.Padding = [10 10 10 10];
    subject_label = uilabel(right_layout, 'Text', 'Subject:', 'FontSize', 18);
    subject_label.Layout.Row = 1;
    subject_label.Layout.Column = 1;
    subject_names = {sub_dirs.name};
    subject_dropdown = uidropdown(right_layout, 'Items', subject_names, 'Value', subject_names{1}, ...
        'FontSize', 18, 'ValueChangedFcn', @subjectChanged);
    subject_dropdown.Layout.Row = 2;
    subject_dropdown.Layout.Column = 1;
    channel_label = uilabel(right_layout, 'Text', 'Channel:', 'FontSize', 18);
    channel_label.Layout.Row = 3;
    channel_label.Layout.Column = 1;
    % ========== dynamic control: channel ===========
    % channel buttons or dropdown
    if n_Ch <= 40
        n_col_ch = min(n_Ch, 8);
        n_row_ch = ceil(n_Ch / n_col_ch);
        channel_panel = uipanel(right_layout);
        channel_panel.Layout.Row = 4;
        channel_panel.Layout.Column = 1;
        channel_panel.Title = '';
        channel_panel.FontSize = 18;
        channel_layout = uigridlayout(channel_panel, [n_row_ch n_col_ch]);
        channel_layout.Padding = [5 5 5 5];
        channel_layout.RowSpacing = 5;
        channel_layout.ColumnSpacing = 5;
        channel_layout.RowHeight = repmat({'1x'},1,n_row_ch);
        channel_layout.ColumnWidth = repmat({'1x'},1,n_col_ch);
        data.channel_buttons = gobjects(n_Ch, 1);
        for ch = 1:n_Ch
            row = ceil(ch/n_col_ch);
            col = mod(ch-1, n_col_ch) + 1;
            data.channel_buttons(ch) = uibutton(channel_layout, 'Text', num2str(ch), ...
                'ButtonPushedFcn', @(btn,event) channelButtonPushed(ch));
            data.channel_buttons(ch).Layout.Row = row;
            data.channel_buttons(ch).Layout.Column = col;
            data.channel_buttons(ch).FontSize = 16;
            data.channel_buttons(ch).BackgroundColor = [0.94 0.94 0.94];
        end
        data.channel_dropdown = [];
    else
        % use dropdown
        channel_panel = uipanel(right_layout);
        channel_panel.Layout.Row = 4;
        channel_panel.Layout.Column = 1;
        channel_panel.Title = '';
        channel_panel.FontSize = 18;
        % status symbol
        channel_items = cell(1, n_Ch);
        key = subject_names{data.current_subject};
        if isKey(data.labels, key)
            labels = data.labels(key);
        else
            labels = nan(n_Ch, n_Seg);
        end
        for ch = 1:n_Ch
            ch_labels = labels(ch,:);
            if all(isnan(ch_labels))
                symbol = '○';
            elseif all(~isnan(ch_labels))
                symbol = '✓';
            else
                symbol = '△';
            end
            channel_items{ch} = sprintf('%s Ch %02d', symbol, ch);
        end
        data.channel_dropdown = uidropdown(channel_panel, 'Items', channel_items, 'Value', channel_items{data.current_channel}, ...
            'FontSize', 22, 'ValueChangedFcn', @(src,evt) channelDropdownChanged(src));
        data.channel_dropdown.Position(3) = 200; % width
        data.channel_dropdown.Position(4) = 40;  % height
        % center
        drawnow; % ensure panel size is updated
        ch_panel_pos = channel_panel.Position;
        data.channel_dropdown.Position(1) = (ch_panel_pos(3) - data.channel_dropdown.Position(3))/2;
        data.channel_dropdown.Position(2) = (ch_panel_pos(4) - data.channel_dropdown.Position(4))/2;
        data.channel_buttons = [];
    end
    % ========== dynamic control: segment ===========
    % segment buttons or dropdown
    segment_label = uilabel(right_layout, 'Text', 'Segment:', 'FontSize', 18);
    segment_label.Layout.Row = 5;
    segment_label.Layout.Column = 1;
    if n_Seg <= 16
        n_col_seg = min(n_Seg, 8);
        n_row_seg = ceil(n_Seg / n_col_seg);
        segment_panel = uipanel(right_layout);
        segment_panel.Layout.Row = 6;
        segment_panel.Layout.Column = 1;
        segment_panel.Title = '';
        segment_panel.FontSize = 18;
        segment_layout = uigridlayout(segment_panel, [n_row_seg n_col_seg]);
        segment_layout.Padding = [5 5 5 5];
        segment_layout.ColumnSpacing = 10;
        segment_layout.ColumnWidth = repmat({'1x'},1,n_col_seg);
        segment_layout.RowHeight = repmat({'1x'},1,n_row_seg);
        data.segment_buttons = gobjects(n_Seg, 1);
        for seg = 1:n_Seg
            row = ceil(seg/n_col_seg);
            col = mod(seg-1, n_col_seg) + 1;
            data.segment_buttons(seg) = uibutton(segment_layout, 'Text', num2str(seg), ...
                'ButtonPushedFcn', @(btn,event) segmentButtonPushed(seg));
            data.segment_buttons(seg).Layout.Row = row;
            data.segment_buttons(seg).Layout.Column = col;
            data.segment_buttons(seg).FontSize = 20;
            data.segment_buttons(seg).BackgroundColor = [0.94 0.94 0.94];
        end
        data.segment_dropdown = [];
    else
        % use dropdown
        segment_panel = uipanel(right_layout);
        segment_panel.Layout.Row = 6;
        segment_panel.Layout.Column = 1;
        segment_panel.Title = '';
        segment_panel.FontSize = 18;
        segment_items = cell(1, n_Seg);
        key = subject_names{data.current_subject};
        if isKey(data.labels, key)
            labels = data.labels(key);
        else
            labels = nan(n_Ch, n_Seg);
        end
        for seg = 1:n_Seg
            seg_label = labels(data.current_channel, seg);
            if isnan(seg_label)
                symbol = '○';
            elseif seg_label == 0
                symbol = '✓';
            elseif seg_label == 1
                symbol = '✗';
            else
                symbol = '○';
            end
            segment_items{seg} = sprintf('%s Seg %02d', symbol, seg);
        end
        data.segment_dropdown = uidropdown(segment_panel, 'Items', segment_items, 'Value', segment_items{data.current_segment}, ...
            'FontSize', 22, 'ValueChangedFcn', @(src,evt) segmentDropdownChanged(src));
        data.segment_dropdown.Position(3) = 200; % width
        data.segment_dropdown.Position(4) = 40;  % height
        % center
        drawnow;
        seg_panel_pos = segment_panel.Position;
        data.segment_dropdown.Position(1) = (seg_panel_pos(3) - data.segment_dropdown.Position(3))/2;
        data.segment_dropdown.Position(2) = (seg_panel_pos(4) - data.segment_dropdown.Position(4))/2;
        data.segment_buttons = [];
    end
    save_load_panel = uigridlayout(right_layout, [1 2]);
    save_load_panel.Layout.Row = 8;
    save_load_panel.Layout.Column = 1;
    save_load_panel.ColumnWidth = {'1x','1x'};
    save_load_panel.RowHeight = {40};
    load_button = uibutton(save_load_panel, 'Text', 'Load', ...
        'ButtonPushedFcn', @loadLabels, 'FontSize', 18);
    load_button.Layout.Row = 1;
    load_button.Layout.Column = 1;
    save_btn = uibutton(save_load_panel, 'Text', 'Save', ...
        'ButtonPushedFcn', @(src,event) saveLabels(src, event, fig, status_bar), ...
        'FontSize', 18);
    save_btn.Layout.Row = 1;
    save_btn.Layout.Column = 2;
    % auto load labels.mat when start
    try
        save_folder = root_dir;
        if exist(fullfile(save_folder, 'labels.mat'), 'file')
            vars = load(fullfile(save_folder, 'labels.mat'));
            if isfield(vars, 'all_labels')
                all_labels = vars.all_labels;
                label_keys = fieldnames(all_labels);
                % check if field name and subject_names are one-to-one
                mismatch = false;
                msg = '';
                if length(label_keys) ~= length(subject_names)
                    mismatch = true;
                    msg = sprintf('Number of subjects in labels.mat (%d) does not match current data (%d).', length(label_keys), length(subject_names));
                elseif ~all(strcmp(label_keys, subject_names'))
                    mismatch = true;
                    % find extra and missing
                    missing = setdiff(subject_names, label_keys);
                    extra = setdiff(label_keys, subject_names);
                    msg = 'Subject names in labels.mat do not match current data.\n';
                    if ~isempty(missing)
                        msg = [msg, 'Missing in labels.mat: ', strjoin(missing, ', '), '\n'];
                    end
                    if ~isempty(extra)
                        msg = [msg, 'Extra in labels.mat: ', strjoin(extra, ', '), '\n'];
                    end
                    % order mismatch
                    if isempty(missing) && isempty(extra)
                        msg = [msg, 'Subject order in labels.mat does not match current data.'];
                    end
                end
                if mismatch
                    uialert(fig, msg, 'Subject List Mismatch');
                    return;
                end
                label_keys = fieldnames(all_labels);
                if ~isempty(label_keys)
                    first_label = all_labels.(label_keys{1});
                    [label_ch, label_seg] = size(first_label);
                    if label_ch ~= n_Ch || label_seg ~= n_Seg
                        uialert(fig, sprintf(['The number of channels/segments in the saved labels does not match the current data!\n\n', ...
                            '  labels.mat: %d channels, %d segments\n\n  Current data: %d channels, %d segments\n\n', ...
                            'If you want to continue or relabel using the saved labels, please regenerate the images using the segment count from labels.mat.\n\n', ...
                            'If you want to start over with the new segmented data, simply start labeling and the old labels will be overwritten.'], ...
                            label_ch, label_seg, n_Ch, n_Seg), ...
                            'Labels/Data Mismatch');
                        return;
                    else
                        for i = 1:n_Sub
                            key = subject_names{i};
                            if isfield(all_labels, key)
                                data.labels(key) = all_labels.(key);
                            end
                        end
                        status_bar.Text = 'Labels loaded successfully';
                        status_bar.FontColor = [0 0.5 0];
                        t = timer('StartDelay',5,'TimerFcn',@(~,~) resetStatusColor()); start(t);
                    end
                end
            end
        else
            status_bar.Text = 'No saved labels found';
            status_bar.FontColor = [0.8 0 0];
            t = timer('StartDelay',5,'TimerFcn',@(~,~) resetStatusColor()); start(t);
        end
    catch ME
        status_bar.Text = ['Load failed: ' ME.message];
        status_bar.FontColor = [0.8 0 0];
        t = timer('StartDelay',5,'TimerFcn',@(~,~) resetStatusColor()); start(t);
    end
    % auto save every 30s
    auto_save_timer = timer('ExecutionMode','fixedRate','Period',30,'TimerFcn',@(~,~) autoSaveLabels());
    start(auto_save_timer);
    fig.CloseRequestFcn = @closeFigWithTimer;
    % update subject dropdown with symbol
    function [symbol, html_symbol] = get_subject_symbol(labels)
        if all(isnan(labels), 'all')
            symbol = '◯'; html_symbol = '<b>◯</b>';
        elseif all(~isnan(labels(:)))
            symbol = '✓'; html_symbol = '<b>✓</b>';
        else
            symbol = '△'; html_symbol = '<b>△</b>';
        end
    end
    function updateSubjectDropdown()
        items = cell(1, n_Sub);
        for i = 1:n_Sub
            key = subject_names{i};
            if isKey(data.labels, key)
                labels = data.labels(key);
            else
                labels = nan(n_Ch, n_Seg);
            end
            [symbol, ~] = get_subject_symbol(labels);
            items{i} = sprintf('%s %s', symbol, key);
        end
        subject_dropdown.Items = items;
        if data.current_subject <= numel(items)
            subject_dropdown.Value = items{data.current_subject};
        end
    end
    updateSubjectDropdown();
    % ================== Display Update ====================
    % update display
    function updateDisplay()
        subject = subject_names{data.current_subject};
        if isKey(data.labels, subject)
            labels = data.labels(subject);
        else
            labels = nan(n_Ch, n_Seg);
        end
        channel = data.current_channel;
        segment = data.current_segment;
        % refresh channel dropdown symbol
        if ~isempty(data.channel_dropdown)
            channel_items = cell(1, n_Ch);
            for ch = 1:n_Ch
                ch_labels = labels(ch,:);
                if all(isnan(ch_labels))
                    symbol = '○';
                elseif all(~isnan(ch_labels))
                    symbol = '✓';
                else
                    symbol = '△';
                end
                channel_items{ch} = sprintf('%s Ch %02d', symbol, ch);
            end
            data.channel_dropdown.Items = channel_items;
            data.channel_dropdown.Value = channel_items{channel};
        end
        % refresh segment dropdown symbol
        if ~isempty(data.segment_dropdown)
            segment_items = cell(1, n_Seg);
            for seg = 1:n_Seg
                seg_label = labels(channel, seg);
                if isnan(seg_label)
                    symbol = '○';
                elseif seg_label == 0
                    symbol = '✓';
                elseif seg_label == 1
                    symbol = '✗';
                else
                    symbol = '○';
                end
                segment_items{seg} = sprintf('%s Seg %02d', symbol, seg);
            end
            data.segment_dropdown.Items = segment_items;
            data.segment_dropdown.Value = segment_items{segment};
        end
        [symbol, ~] = get_subject_symbol(labels);
        Sch_app = [];
        if isappdata(0, 'Sch_global')
            Sch_app = getappdata(0, 'Sch_global');
        end
        if ismember(channel, Sch_app)
            type_str = '<font color="red">Short</font>';
        else
            type_str = 'Long';
        end
        status_label.Text = sprintf('%s Subject %d - %s, Channel %02d, Segment %02d, %s', symbol, data.current_subject, subject, channel, segment, type_str);
        status_label.FontWeight = 'bold';
        status_label.Interpreter = 'html';
        % channel button highlight and mark color logic
        if ~isempty(data.channel_buttons)
            for ch = 1:n_Ch
                if isvalid(data.channel_buttons(ch))
                    lbl = labels;
                    if ch <= size(lbl,1)
                        ch_labeled = all(~isnan(lbl(ch, :)));
                    else
                        ch_labeled = false;
                    end
                    if ch_labeled
                        base_color = [0.6 0.6 0.6]; % dark gray
                    else
                        base_color = [0.94 0.94 0.94]; % light gray
                    end
                    if ch == channel
                        data.channel_buttons(ch).BackgroundColor = min(base_color + 0.15, 1);
                        data.channel_buttons(ch).FontWeight = 'bold';
                    else
                        data.channel_buttons(ch).BackgroundColor = base_color;
                        data.channel_buttons(ch).FontWeight = 'normal';
                    end
                end
            end
        end
        % segment button highlight
        if ~isempty(data.segment_buttons)
            for seg = 1:n_Seg
                if isvalid(data.segment_buttons(seg))
                    lbl = labels;
                    if channel <= size(lbl,1) && seg <= size(lbl,2)
                        seg_label = lbl(channel, seg);
                    else
                        seg_label = nan;
                    end
                    if ~isnan(seg_label)
                        if seg_label == 1
                            base_color = [1 0.7 0.7]; % bad red
                        elseif seg_label == 0
                            base_color = [0.7 1 0.7]; % good green
                        else
                            base_color = [0.94 0.94 0.94];
                        end
                    else
                        base_color = [0.94 0.94 0.94];
                    end
                    if seg == segment
                        data.segment_buttons(seg).BackgroundColor = min(base_color + 0.15, 1);
                        data.segment_buttons(seg).FontWeight = 'bold';
                    else
                        data.segment_buttons(seg).BackgroundColor = base_color;
                        data.segment_buttons(seg).FontWeight = 'normal';
                    end
                end
            end
        end
        % show images
        spectrum_file = fullfile(root_dir, subject, 'Spectrum_image', ...
            sprintf('%s_Spectrum_Ch_%02d_Seg_%02d.jpg', subject, channel, segment));
        cwt_file = fullfile(root_dir, subject, 'CWT_image', ...
            sprintf('%s_Original_CWT_Ch_%02d_Seg_%02d.jpg', subject, channel, segment));
        cla(spectrum_ax); cla(cwt_ax);
        if exist(spectrum_file, 'file')
            img = imread(spectrum_file);
            imshow(img, 'Parent', spectrum_ax);
            axis(spectrum_ax, 'tight');
        else
            title(spectrum_ax, 'No spectrum image');
        end
        if exist(cwt_file, 'file')
            img = imread(cwt_file);
            imshow(img, 'Parent', cwt_ax);
            axis(cwt_ax, 'tight');
        else
            title(cwt_ax, 'No CWT image');
        end
    end
    function buttonPushed(btn, callback, pressedColor)
        originalColor = btn.BackgroundColor;
        btn.BackgroundColor = pressedColor;
        drawnow;
        callback();
        pause(0.1);
        if isvalid(btn)
            btn.BackgroundColor = originalColor;
        end
    end
    function prevButtonPushed(~, ~)
        if data.current_segment > 1
            data.current_segment = data.current_segment - 1;
        elseif data.current_channel > 1
            data.current_channel = data.current_channel - 1;
            data.current_segment = n_Seg;
        elseif data.current_subject > 1
            data.current_subject = data.current_subject - 1;
            data.current_channel = 1;
            data.current_segment = 1;
            subject_dropdown.Value = subject_names{data.current_subject};
        end
        updateDisplay();
    end
    function nextButtonPushed(~, ~)
        if data.current_segment < n_Seg
            data.current_segment = data.current_segment + 1;
        elseif data.current_channel < n_Ch
            data.current_channel = data.current_channel + 1;
            data.current_segment = 1;
        elseif data.current_subject < n_Sub
            data.current_subject = data.current_subject + 1;
            data.current_channel = 1;
            data.current_segment = 1;
            subject_dropdown.Value = subject_names{data.current_subject};
        end
        updateDisplay();
    end
    function labelButtonPushed(label)
        % directly use subject_names{data.current_subject}
        subject = subject_names{data.current_subject};
        key = subject;
        if ~isKey(data.labels, key)
            data.labels(key) = nan(n_Ch, n_Seg);
        end
        labels = data.labels(key);
        labels(data.current_channel, data.current_segment) = label;
        data.labels(key) = labels;
        updateSubjectDropdown();
        updateDisplay();
        nextButtonPushed();
    end
    function channelButtonPushed(ch)
        data.current_channel = ch;
        updateDisplay();
    end
    function segmentButtonPushed(seg)
        data.current_segment = seg;
        updateDisplay();
    end
    function subjectChanged(src, ~)
        val = src.Value;
        if startsWith(val, '✓ ') || startsWith(val, '◯ ') || startsWith(val, '△ ')
            val = val(3:end);
        end
        idx = find(strcmp(subject_names, val));
        if ~isempty(idx)
            data.current_subject = idx;
            data.current_channel = 1;
            data.current_segment = 1;
            updateDisplay();
        end
    end
    function saveLabels(~, ~, fig, status_bar)
        save_folder = root_dir;
        all_labels = struct();
        for i = 1:n_Sub
            key = subject_names{i};
            if isKey(data.labels, key)
                all_labels.(key) = data.labels(key);
            else
                all_labels.(key) = nan(n_Ch, n_Seg);
            end
        end
        save(fullfile(save_folder, 'labels.mat'), 'all_labels');
        status_bar.Text = 'Labels saved!';
        status_bar.FontColor = [0 0.5 0];
        updateSubjectDropdown();
    end
    function loadLabels(~, ~)
        save_folder = root_dir;
        if exist(fullfile(save_folder, 'labels.mat'), 'file')
            vars = load(fullfile(save_folder, 'labels.mat'));
            if isfield(vars, 'all_labels')
                all_labels = vars.all_labels;
                % check labels dimension
                label_keys = fieldnames(all_labels);
                if ~isempty(label_keys)
                    first_label = all_labels.(label_keys{1});
                    [label_ch, label_seg] = size(first_label);
                    if label_ch ~= n_Ch || label_seg ~= n_Seg
                        uialert(fig, sprintf(['The number of channels/segments in the saved labels does not match the current image!\n\n', ...
                            '  labels.mat: %d channels, %d segments\n\n  Current image: %d channels, %d segments\n\n', ...
                            'If you want to continue or relabel using the saved labels, please regenerate the images using the segment count as in labels.mat.\n\n', ...
                            'If you want to start over with the new segmented image, simply start labeling and the old labels will be overwritten.'], ...
                            label_ch, label_seg, n_Ch, n_Seg), ...
                            'Labels/Data Mismatch');
                        return;
                    end
                end
                for i = 1:n_Sub
                    key = subject_names{i};
                    if isfield(all_labels, key)
                        data.labels(key) = all_labels.(key);
                    end
                end
                status_bar.Text = 'Labels loaded!';
                status_bar.FontColor = [0 0.5 0];
                updateSubjectDropdown();
                updateDisplay();
            end
        end
    end
    function keyPressCallback(~, event)
        switch lower(event.Key)
            case 'g'
                % G for good
                buttonPushed(good_button, @() labelButtonPushed(0), [0.6 0.9 0.6]);
            case 'b'
                % B for bad
                buttonPushed(bad_button, @() labelButtonPushed(1), [0.9 0.6 0.6]);
            case 'leftarrow'
                % left arrow for previous
                buttonPushed(prev_button, @prevButtonPushed, [0.8 0.8 0.8]);
            case 'rightarrow'
                % right arrow for next
                buttonPushed(next_button, @nextButtonPushed, [0.8 0.8 0.8]);
        end
    end
    % ========== channel/segment dropdown callback ==========
    function channelDropdownChanged(src)
        val = src.Value;
        tokens = regexp(val, 'Ch (\d+)$', 'tokens');
        if ~isempty(tokens)
            data.current_channel = str2double(tokens{1}{1});
            updateDisplay();
        end
    end
    function segmentDropdownChanged(src)
        val = src.Value;
        tokens = regexp(val, 'Seg (\d+)$', 'tokens');
        if ~isempty(tokens)
            data.current_segment = str2double(tokens{1}{1});
            updateDisplay();
        end
    end
    function closeFigWithTimer(src, ~)
        stop(auto_save_timer);
        delete(auto_save_timer);
        delete(src);
    end
    function autoSaveLabels()
        try
            save_folder = root_dir;
            all_labels = struct();
            for i = 1:n_Sub
                key = subject_names{i};
                if isKey(data.labels, key)
                    all_labels.(key) = data.labels(key);
                else
                    all_labels.(key) = nan(n_Ch, n_Seg);
                end
            end
            save(fullfile(save_folder, 'labels.mat'), 'all_labels');
            if isvalid(status_bar)
                current_time = datestr(now, 'HH:MM:SS');
                status_bar.Text = sprintf('Auto-saved successfully at %s', current_time);
                status_bar.FontColor = [0 0.5 0];
                t = timer('StartDelay',5,'TimerFcn',@(~,~) resetStatusColor()); start(t);
            end
        catch ME
            if isvalid(status_bar)
                current_time = datestr(now, 'HH:MM:SS');
                status_bar.Text = sprintf('Auto-save failed at %s: %s', current_time, ME.message);
                status_bar.FontColor = [0.8 0 0];
                t = timer('StartDelay',5,'TimerFcn',@(~,~) resetStatusColor()); start(t);
            end
        end
    end
    function resetStatusColor()
        try
            if isvalid(status_bar)
                status_bar.FontColor = [0 0 0];
            end
        catch
        end
    end
    updateDisplay();
    % set keyboard shortcut
    fig.KeyPressFcn = @keyPressCallback;
end 