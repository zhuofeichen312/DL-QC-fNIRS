function fitted_peaks_results = fitHeartbeatSpectrum(oxyHb, SamplingRate, good_ch, QC_output_folder, bandwidth_method, visible, sub_name)
    % fitHeartbeatSpectrum - Fit heartbeat spectrum and calculate bandwidth
    % Inputs:
    %   oxyHb - Oxygenated hemoglobin data
    %   SamplingRate - Sampling rate in Hz
    %   good_ch - Best channels indices (based on signal quality metrics)
    %   QC_output_folder - Output folder path (if false, do not save images)
    %   bandwidth_method - Method to calculate bandwidth ('FWHM', 'FWQM', 'FW10M', '10dB', '20dB', 'all')
    %   visible - Control figure visibility ('on' or 'off')
    %   sub_name - Subject name
    
    % Set default value for visible if not provided
    if nargin < 6
        visible = 'off';
    end
    
    % findpeaks.m is shadowed by Homer2 or other packages, remove temporarily
    findpeaks_paths = which('findpeaks', '-all');
    matlab_findpeaks_idx = find(contains(findpeaks_paths, ['toolbox', filesep, 'signal', filesep]), 1);

    if isempty(matlab_findpeaks_idx)
        error('MATLAB built-in findpeaks is not installed or not available!');
    end

    % remove other findpeaks paths
    remove_paths = {};
    for i = 1:length(findpeaks_paths)
        if i ~= matlab_findpeaks_idx
            [remove_path, ~, ~] = fileparts(findpeaks_paths{i});
            rmpath(remove_path);
            remove_paths{end+1} = remove_path; %#ok<AGROW>
        end
    end

    %% ------------------------- Parameters ------------------------------
    % Savitzky-Golay filter for smoothing PSD
    SG_poly_order = 3;
    SG_framelen_percent = 0.05; % Percentage of PSD length

    % Aperiodic fit parameters (polynomial degree for fit on dB spectrum)
    aperiodic_poly_degree = 3; 

    % Heartbeat frequency range for peak detection and fitting
    heartbeat_range = [0.7, 3.0]; % incase neonate

    % Peak detection parameters on the flattened dB spectrum
    findpeaks_min_prominence_dB = 0.5; % Minimum prominence for a peak (dB)

    % Gaussian fitting window parameters
    gaussian_fit_window_factor = 2.0; % Multiplies half-width of findpeaks output

    % Output subfolder
    output_subfolder = 'HB_fitting_spec_image';
    if islogical(QC_output_folder) && ~QC_output_folder
        save_fig = false;
    elseif ischar(QC_output_folder) && strcmpi(QC_output_folder,'false')
        save_fig = false;
    else
        save_fig = true;
        output_path = fullfile(QC_output_folder, output_subfolder);
        mkdir(output_path);
    end

    % Initialize results structure
    n_channels = length(good_ch);
    fitted_peaks_results = struct('Channel', num2cell(good_ch), ...
                                'CF', cell(1, n_channels), ...
                                'Power', cell(1, n_channels), ...
                                'BW_FWHM', cell(1, n_channels), ...
                                'BW_FWQM', cell(1, n_channels), ...
                                'BW_FW10M', cell(1, n_channels), ...
                                'BW_10dB', cell(1, n_channels), ...
                                'BW_20dB', cell(1, n_channels), ...
                                'R2', cell(1, n_channels), ...
                                'ErrorMessage', cell(1, n_channels));

    % Check if good_ch is empty
    if isempty(good_ch)
        error('Input good_ch is empty. No channels to process. This will affect heartbeat frequency analysis.');
    end

    % fprintf('    Heartbeat Spectral Fitting for %d Best Channels...\n', n_channels);

    %% --- Start Processing Per best Channel ---
    for ch_idx = 1:n_channels
        ch = good_ch(ch_idx);
        current_oxyHb_data = oxyHb(:, ch);

        % Calculate PSD using Welch's method (linear power)
        [Pxx_oxy, f_oxy] = pwelch(current_oxyHb_data, [], [], [], SamplingRate);
        
        % Remove DC component and very low frequencies
        min_freq = 0.1; % Start from 0.1 Hz
        valid_freq_idx = f_oxy >= min_freq;
        f_oxy = f_oxy(valid_freq_idx);
        Pxx_oxy = Pxx_oxy(valid_freq_idx);
        
        % Smooth the PSD
        SG_frame_len = round(length(Pxx_oxy) * SG_framelen_percent);
        if mod(SG_frame_len, 2) == 0
            SG_frame_len = SG_frame_len + 1; % Must be odd
        end

        psd_smooth_linear = sgolayfilt(Pxx_oxy, SG_poly_order, SG_frame_len);
        psd_smooth_linear(psd_smooth_linear < 0) = eps; % Ensure non-negativity, use eps for log

        % Convert smoothed PSD to dB
        psd = 10 * log10(psd_smooth_linear);

        % Fit Aperiodic Component (Polynomial fit on dB spectrum)
        ap_coeffs = polyfit(f_oxy, psd, aperiodic_poly_degree);
        ap_fit = polyval(ap_coeffs, f_oxy);

        % Flattened Spectrum
        flat_spec = psd - ap_fit;

        % Detect Single Peak on the Flattened Spectrum within Heartbeat Range
        idx_hb_range_logical = (f_oxy >= heartbeat_range(1) & f_oxy <= heartbeat_range(2));
        freq_hb_range = f_oxy(idx_hb_range_logical);
        flatspec_hb_range = flat_spec(idx_hb_range_logical);

        [pks_val_dB, pk_locs_idx, pk_widths_samples, pk_proms_dB] = ...
            findpeaks(flatspec_hb_range, ...
                      'MinPeakProminence', findpeaks_min_prominence_dB, ...
                      'SortStr', 'descend', ... % Sort by prominence
                      'NPeaks', 1);            % Select only the most prominent peak

        if isempty(pks_val_dB)
            fitted_peaks_results(ch_idx).ErrorMessage = 'No peak detected';
            continue;
        end
        
        try
            % Properties of the detected single primary peak
            detected_peak_freq_Hz = freq_hb_range(pk_locs_idx(1));
            detected_peak_amplitude_dB = pks_val_dB(1);
            
            % Calculate peak width in Hz for initial fit window
            half_width_samples = round(pk_widths_samples(1) / 2);
            idx_w_start = max(1, pk_locs_idx(1) - half_width_samples);
            idx_w_end   = min(length(freq_hb_range), pk_locs_idx(1) + half_width_samples);
            detected_peak_width_Hz = freq_hb_range(idx_w_end) - freq_hb_range(idx_w_start);
            
            % Gaussian Fitting
            half_window_for_fit_Hz = gaussian_fit_window_factor * (detected_peak_width_Hz / 2);
            idx_fit_segment_logical = (freq_hb_range >= (detected_peak_freq_Hz - half_window_for_fit_Hz)) & ...
                                      (freq_hb_range <= (detected_peak_freq_Hz + half_window_for_fit_Hz));
            
            freq_segment_fit = freq_hb_range(idx_fit_segment_logical);
            flat_spec_segment_fit_dB = flatspec_hb_range(idx_fit_segment_logical);

            gauss_model = fittype('gauss1');
            
            % Initial guesses and bounds
            a1_guess = detected_peak_amplitude_dB;
            b1_guess = detected_peak_freq_Hz;
            c1_guess = detected_peak_width_Hz / (2 * sqrt(log(2)));

            opts = fitoptions(gauss_model);
            opts.StartPoint = [a1_guess, b1_guess, c1_guess];
            opts.Lower = [0, min(freq_segment_fit), 1e-3];
            opts.Upper = [a1_guess*2, max(freq_segment_fit), (max(freq_segment_fit)-min(freq_segment_fit))];
            opts.Robust = 'LAR';
            opts.Display = 'off';  % 关闭拟合过程的命令行输出

            [fit_result, gof] = fit(freq_segment_fit(:), flat_spec_segment_fit_dB(:), gauss_model, opts);
            
            % Calculate all bandwidth methods based on Gaussian fit
            sigma = fit_result.c1;  % Standard deviation of the Gaussian
            BW_FWHM = 2 * sigma * sqrt(log(2));  % FWHM = 2.355 * sigma
            BW_FWQM = 2 * sigma * sqrt(log(4));  % FWQM = 2.665 * sigma
            BW_FW10M = 2 * sigma * sqrt(log(10));  % FW10M = 3.035 * sigma
            BW_10dB = 2 * sigma * sqrt(log(10));  % -10dB bandwidth
            BW_20dB = 2 * sigma * sqrt(log(100));  % -20dB bandwidth
            
            % Store results
            fitted_peaks_results(ch_idx).BW_FWHM = BW_FWHM;
            fitted_peaks_results(ch_idx).BW_FWQM = BW_FWQM;
            fitted_peaks_results(ch_idx).BW_FW10M = BW_FW10M;
            fitted_peaks_results(ch_idx).BW_10dB = BW_10dB;
            fitted_peaks_results(ch_idx).BW_20dB = BW_20dB;
            fitted_peaks_results(ch_idx).CF = fit_result.b1;
            fitted_peaks_results(ch_idx).Power = fit_result.a1;
            fitted_peaks_results(ch_idx).R2 = gof.rsquare;
            fitted_peaks_results(ch_idx).ErrorMessage = '';
            
            % Visualization: Single main plot
            fig = figure('Visible', visible, 'Name', sprintf('Channel %d Spectral Fit', ch), 'Position', [100 100 900 700]);
            hold on;
            
            % Gaussian Fit (only in heartbeat range)
            idx_hb_range_logical = (f_oxy >= heartbeat_range(1) & f_oxy <= heartbeat_range(2));
            freq_hb_range = f_oxy(idx_hb_range_logical);
            gauss_fit = zeros(size(f_oxy));
            if ~isnan(fitted_peaks_results(ch_idx).CF)
                c1 = fitted_peaks_results(ch_idx).BW_FWHM / (2 * sqrt(log(2)));
                gauss_fit(idx_hb_range_logical) = fitted_peaks_results(ch_idx).Power * ...
                    exp(-((freq_hb_range - fitted_peaks_results(ch_idx).CF) ./ c1).^2);
                
                % Fill only the area between ap fit and full model (plot first to be at bottom)
                h_fill = fill([freq_hb_range; flipud(freq_hb_range)], ...
                         [ap_fit(idx_hb_range_logical) + gauss_fit(idx_hb_range_logical); flipud(ap_fit(idx_hb_range_logical))], ...
                         [0.5 1 0.5], 'FaceAlpha', 0.4, 'EdgeColor', 'none', 'HandleVisibility', 'off');
                uistack(h_fill, 'bottom');  % Ensure fill is at bottom
            end
            
            % Smoothed PSD (full range)
            plot(f_oxy, psd, 'k', 'LineWidth', 1.5, 'DisplayName', 'Smoothed PSD');
            
            % Aperiodic Fit (full range)
            plot(f_oxy, ap_fit, 'b--', 'LineWidth', 2, 'HandleVisibility', 'off');
            
            if ~isnan(fitted_peaks_results(ch_idx).CF)
                % Full Model (Aperiodic + Gaussian)
                plot(f_oxy, ap_fit + gauss_fit, 'r', 'LineWidth', 2, 'DisplayName', 'Fitting Model');
                
                % Get peak parameters
                CF = fitted_peaks_results(ch_idx).CF;
                Power = fitted_peaks_results(ch_idx).Power;
                
                % Find closest frequency point to CF
                [~, cf_idx] = min(abs(f_oxy - CF));
                peak_y = ap_fit(cf_idx) + Power;
                
                % Get y range for vertical line (from aperiodic fit to gaussian peak at CF)
                gauss_y_min = ap_fit(cf_idx);
                gauss_y_max = peak_y;
                
                % Vertical line for CF (dark green with transparency)
                plot([CF, CF], [gauss_y_min, gauss_y_max], 'Color', [0 0.5 0 0.5], 'LineWidth', 2, 'HandleVisibility', 'off');
                text(CF - BW_FWHM, gauss_y_min - (gauss_y_max - gauss_y_min)*0.3, sprintf('CF: %.2f Hz', CF), 'Color', [0 0.5 0], 'FontSize', 12, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                
                % Always plot FWHM line
                fwhm_y = ap_fit(cf_idx) + Power/2;
                plot([CF-BW_FWHM/2, CF+BW_FWHM/2], [fwhm_y, fwhm_y], 'Color', [0 0.5 0 0.5], 'LineWidth', 2, 'DisplayName', sprintf('FWHM (%.2f Hz)', BW_FWHM));
                text(CF + BW_FWHM, fwhm_y, sprintf('FWHM: %.2f Hz', BW_FWHM), 'Color', [0 0.5 0], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                
                % Plot bandwidth based on selected method
                switch bandwidth_method
                    case 'FWHM'
                        % FWHM already plotted above
                    case 'FWQM'
                        fwqm_y = ap_fit(cf_idx) + Power/4;
                        plot([CF-BW_FWQM/2, CF+BW_FWQM/2], [fwqm_y, fwqm_y], 'Color', [0 0 1 0.5], 'LineWidth', 2, 'DisplayName', sprintf('FWQM (%.2f Hz)', BW_FWQM));
                        text(CF + BW_FWQM/2, fwqm_y, sprintf('FWQM: %.2f Hz', BW_FWQM), 'Color', [0 0 1], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                    case 'FW10M'
                        fw10m_y = ap_fit(cf_idx) + Power/10;
                        plot([CF-BW_FW10M/2, CF+BW_FW10M/2], [fw10m_y, fw10m_y], 'Color', [1 0.5 0 0.5], 'LineWidth', 2, 'DisplayName', sprintf('FW10M (%.2f Hz)', BW_FW10M));
                        text(CF + BW_FW10M/2, fw10m_y, sprintf('FW10M: %.2f Hz', BW_FW10M), 'Color', [1 0.5 0], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                    case '10dB'
                        bw_10db_y = ap_fit(cf_idx) + Power - 10;
                        plot([CF-BW_10dB/2, CF+BW_10dB/2], [bw_10db_y, bw_10db_y], 'Color', [0.5 0 0.5 0.5], 'LineWidth', 2, 'DisplayName', sprintf('-10dB (%.2f Hz)', BW_10dB));
                        text(CF + BW_10dB/2, bw_10db_y, sprintf('-10dB: %.2f Hz', BW_10dB), 'Color', [0.5 0 0.5], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                    
                        bw_20db_y = ap_fit(cf_idx) + Power - 20;
                        plot([CF-BW_20dB/2, CF+BW_20dB/2], [bw_20db_y, bw_20db_y], 'Color', [0 0.5 0.5 0.5], 'LineWidth', 2, 'DisplayName', sprintf('-20dB (%.2f Hz)', BW_20dB));
                        text(CF + BW_20dB/2, bw_20db_y, sprintf('-20dB: %.2f Hz', BW_20dB), 'Color', [0 0.5 0.5], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                    case 'all'
                        % Plot all bandwidth methods except FWHM (already plotted)
                        fwqm_y = ap_fit(cf_idx) + Power/4;
                        plot([CF-BW_FWQM/2, CF+BW_FWQM/2], [fwqm_y, fwqm_y], 'Color', [0 0 1 0.5], 'LineWidth', 2, 'DisplayName', sprintf('FWQM (%.2f Hz)', BW_FWQM));
                        text(CF + BW_FWQM/2, fwqm_y, sprintf('FWQM: %.2f Hz', BW_FWQM), 'Color', [0 0 1], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                        
                        fw10m_y = ap_fit(cf_idx) + Power/10;
                        plot([CF-BW_FW10M/2, CF+BW_FW10M/2], [fw10m_y, fw10m_y], 'Color', [1 0.5 0 0.5], 'LineWidth', 2, 'DisplayName', sprintf('FW10M (%.2f Hz)', BW_FW10M));
                        text(CF + BW_FW10M/2, fw10m_y, sprintf('FW10M: %.2f Hz', BW_FW10M), 'Color', [1 0.5 0], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                        
                        bw_10db_y = ap_fit(cf_idx) + Power - 10;
                        plot([CF-BW_10dB/2, CF+BW_10dB/2], [bw_10db_y, bw_10db_y], 'Color', [0.5 0 0.5 0.5], 'LineWidth', 2, 'DisplayName', sprintf('-10dB (%.2f Hz)', BW_10dB));
                        text(CF + BW_10dB/2, bw_10db_y, sprintf('-10dB: %.2f Hz', BW_10dB), 'Color', [0.5 0 0.5], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                        
                        bw_20db_y = ap_fit(cf_idx) + Power - 20;
                        plot([CF-BW_20dB/2, CF+BW_20dB/2], [bw_20db_y, bw_20db_y], 'Color', [0 0.5 0.5 0.5], 'LineWidth', 2, 'DisplayName', sprintf('-20dB (%.2f Hz)', BW_20dB));
                        text(CF + BW_20dB/2, bw_20db_y, sprintf('-20dB: %.2f Hz', BW_20dB), 'Color', [0 0.5 0.5], 'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
                end
            end
            
            % Legend, labels, title
            legend('show', 'Location', 'northeast');
            xlabel('Frequency (Hz)');
            ylabel('Power (dB/Hz)');
            title(sprintf('[Sub%s] Ch %02d : Heartbeat Spectral Fit', sub_name, ch), 'FontWeight', 'bold', 'FontSize', 16, 'Interpreter', 'none');
            % grid on;
            xlim([min_freq, max(f_oxy)]); % Show from min_freq to max frequency
            hold off;
            
            % Save the figure as JPG !!!!!! CHANGE TO SVG (21.07)
            if save_fig
                try
                    fig_filename_jpg = fullfile(output_path, sprintf('Sub_%s_HB_spectral_fitting_%02d.fig', sub_name, ch));
                    saveas(fig, fig_filename_jpg);
                catch ME
                    fitted_peaks_results(ch_idx).ErrorMessage = [fitted_peaks_results(ch_idx).ErrorMessage, '; Failed to save figure: ', ME.message];
                end
            end
            
            % Close the figure if visible is 'off'
            if strcmpi(visible, 'off')
                close(fig);
            end
        catch ME
            fitted_peaks_results(ch_idx).ErrorMessage = ME.message;
            continue;
        end
    end % End loop over channels

    % restore removed paths
    for i = 1:length(remove_paths)
        addpath(remove_paths{i});
    end

    close all;
end


