clc;
clear;
eeglab nogui;

% ===== 路径设置 =====
input_base  = 'C:\Users\Administrator\Desktop\微状态处理\07分频';   % 输入总文件夹
output_base = 'C:\Users\Administrator\Desktop\微状态处理\08脑区平均'; % 输出总文件夹

if ~exist(output_base, 'dir')
    mkdir(output_base);
end

% ===== 脑区通道定义 =====
brain_regions.Frontal   = {'Fp1','Fp2','F3','F4','F7','F8','Fz','FC1','FC2','FC5','FC6'};
brain_regions.Central   = {'C3','C4','Cz','CP1','CP2','CP5','CP6'};
brain_regions.Parietal  = {'P3','P4','Pz','P7','P8'};
brain_regions.Occipital = {'O1','O2'};
brain_regions.Temporal  = {'T7','T8','TP9','TP10','FT9','FT10'};

% ===== 遍历 A/B/C/D 文件夹 =====
subfolders = dir(input_base);
subfolders = subfolders([subfolders.isdir]);
subfolders = subfolders(~ismember({subfolders.name},{'.','..'}));

for s = 1:length(subfolders)
    sub_name = subfolders(s).name;
    sub_in   = fullfile(input_base, sub_name);
    sub_out  = fullfile(output_base, sub_name);
    if ~exist(sub_out, 'dir')
        mkdir(sub_out);
    end
    
    % ===== 遍历 Delta/Theta/Alpha/Beta 文件夹 =====
    freq_folders = dir(sub_in);
    freq_folders = freq_folders([freq_folders.isdir]);
    freq_folders = freq_folders(~ismember({freq_folders.name},{'.','..'}));
    
    for f = 1:length(freq_folders)
        freq_name = freq_folders(f).name;
        freq_in   = fullfile(sub_in, freq_name);
        freq_out  = fullfile(sub_out, freq_name);
        if ~exist(freq_out, 'dir')
            mkdir(freq_out);
        end
        
        % ===== 获取 .set 文件 =====
        files = dir(fullfile(freq_in, '*.set'));
        for i = 1:length(files)
            filename = files(i).name;
            EEG = pop_loadset('filename', filename, 'filepath', freq_in);
            EEG = eeg_checkset(EEG);
            
            chan_labels = {EEG.chanlocs.labels};
            data = EEG.data;  % [通道 × 时间点数]
            
            region_data = struct();
            region_names = fieldnames(brain_regions);
            
            for r = 1:length(region_names)
                region = region_names{r};
                chans  = brain_regions.(region);
                idx    = find(ismember(chan_labels, chans));
                
                if ~isempty(idx)
                    region_data.(region) = mean(data(idx, :), 1);
                else
                    warning('Region %s has no matching channels in %s', region, filename);
                    region_data.(region) = nan(1, size(data,2));
                end
            end
            
            % 保存 .mat 文件
            save_name = fullfile(freq_out, [filename(1:end-4), '.mat']);
            save(save_name, 'region_data');
            fprintf('Processed %s → %s\n', filename, save_name);
        end
    end
end

fprintf('全部16个文件夹脑区平均处理完成！\n');
