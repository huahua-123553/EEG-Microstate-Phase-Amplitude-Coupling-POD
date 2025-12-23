clc; clear;

% 参数
low_freqs = {'Delta', 'Theta'};
high_freqs = {'Alpha', 'Beta'};
regions = {'Frontal','Central','Parietal','Occipital','Temporal'};
data_root = 'E:\ZWH\微状态处理\08脑区平均\';
save_path = 'E:\ZWH\微状态处理\2s0.5步长pac结果\';

fs = 250;                     % 采样率
win_len = 20 * fs;             % 滑窗长度 5秒
step = 0.5 * fs;                % 步长 1秒

% 创建 ABCD 子文件夹
subj_folders = {'A','B','C','D'};
for f = 1:length(subj_folders)
    folder_path = fullfile(save_path, subj_folders{f});
    if ~exist(folder_path, 'dir')
        mkdir(folder_path);
    end
end

% 遍历 ABCD 四个子文件夹
for f = 1:length(subj_folders)
    subj_folder = subj_folders{f};
    
    % 获取该文件夹 Delta 频段下所有被试文件
    delta_files = dir(fullfile(data_root, subj_folder, 'Delta', '*.mat'));
    
    for subj_idx = 1:length(delta_files)
        [~, name, ext] = fileparts(delta_files(subj_idx).name);
        subj_id = [name ext];
        PAC_result = struct();

        % 加载所有频段数据
        data_struct = struct();
        all_freqs = [low_freqs, high_freqs];
        for i = 1:length(all_freqs)
            band = all_freqs{i};
            file_path = fullfile(data_root, subj_folder, band, subj_id);
            if exist(file_path, 'file')
                tmp = load(file_path);
                data_struct.(band) = tmp.region_data;
            else
                warning('文件不存在: %s', file_path);
                continue;
            end
        end

        % 遍历频段组合
        for l = 1:length(low_freqs)
            for h = 1:length(high_freqs)
                low_band = low_freqs{l};
                high_band = high_freqs{h};
                combo_name = [low_band '_' high_band];

                for r1 = 1:length(regions)
                    for r2 = 1:length(regions)
                        region1 = regions{r1};
                        region2 = regions{r2};

                        lf_sig = data_struct.(low_band).(region1);
                        hf_sig = data_struct.(high_band).(region2);

                        min_len = min(length(lf_sig), length(hf_sig));
                        n_windows = floor((min_len - win_len)/step) + 1;
                        mi_series = zeros(1, n_windows);

                        for w = 1:n_windows
                            idx = (w-1)*step + (1:win_len);
                            lf_win = lf_sig(idx);
                            hf_win = hf_sig(idx);

                            lf_phase = angle(hilbert(lf_win));
                            hf_amp = abs(hilbert(hf_win));

                            nbins = 18;
                            edges = linspace(-pi, pi, nbins+1);
                            amp_per_bin = zeros(1, nbins);
                            for b = 1:nbins
                                bin_mask = lf_phase >= edges(b) & lf_phase < edges(b+1);
                                amp_per_bin(b) = mean(hf_amp(bin_mask));
                            end
                            amp_per_bin(isnan(amp_per_bin)) = 0;
                            amp_dist = amp_per_bin / sum(amp_per_bin + eps);
                            MI = (log(nbins) - (-sum(amp_dist .* log(amp_dist + eps)))) / log(nbins);

                            mi_series(w) = MI;
                        end

                        field_name = [region1 '_to_' region2];
                        PAC_result.(combo_name).(field_name) = mi_series;
                    end
                end
            end
        end

        % 保存 PAC 结果到对应 ABCD 子文件夹
        save_file = fullfile(save_path, subj_folder, subj_id);
        save(save_file, 'PAC_result');
        fprintf('完成 %s 文件的 PAC 计算。\n', fullfile(subj_folder, subj_id));
    end
end
