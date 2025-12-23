clear; clc;
eeglab nogui;

% ===== 路径设置 =====
input_base = 'C:\Users\Administrator\Desktop\微状态处理\06切割';  % 输入总文件夹
output_base = 'C:\Users\Administrator\Desktop\微状态处理\07分频';  % 输出总文件夹

% ===== 子文件夹 =====
subfolders = {'A','B','C','D'};

% ===== 频段定义 =====
freq_bands = {
    'Delta',    [1 4];
    'Theta',    [4 8];
    'Alpha',    [8 13];
    'Beta',     [13 20];  % Low Beta
};

% ===== 循环处理每个子文件夹 =====
for s = 1:length(subfolders)
    input_path = fullfile(input_base, subfolders{s});
    output_path = fullfile(output_base, subfolders{s});
    
    if ~exist(output_path, 'dir')
        mkdir(output_path);
    end
    
    % ===== 创建频段文件夹 =====
    for b = 1:size(freq_bands,1)
        band_folder = fullfile(output_path, freq_bands{b,1});
        if ~exist(band_folder, 'dir')
            mkdir(band_folder);
        end
    end
    
    % ===== 获取当前子文件夹下的所有 .set 文件 =====
    EEGFiles = dir(fullfile(input_path, '*.set'));
    
    for i = 1:length(EEGFiles)
        [~, base_name, ~] = fileparts(EEGFiles(i).name);
        fprintf('? 处理文件：%s（%s）\n', EEGFiles(i).name, subfolders{s});
        
        % 读取原始 EEG 文件
        EEG = pop_loadset('filename', EEGFiles(i).name, 'filepath', input_path);
        EEG = eeg_checkset(EEG);
        EEG = pop_reref(EEG, []);  % 可选：全脑平均参考

        % 对每个频段滤波并保存
        for b = 1:size(freq_bands, 1)
            band_name = freq_bands{b,1};
            band_range = freq_bands{b,2};

            EEG_filt = pop_eegfiltnew(EEG, band_range(1), band_range(2));
            EEG_filt.setname = [base_name '_' band_name];

            % 保存到对应频段的文件夹中，文件名保持原名
            out_filename = [base_name '.set'];
            out_path = fullfile(output_path, band_name);
            pop_saveset(EEG_filt, 'filename', out_filename, 'filepath', out_path);

            fprintf('  ? %s -> %s\n', band_name, fullfile(out_path, out_filename));
        end
        fprintf('\n');
    end
end

fprintf('? 所有子文件夹的文件已按频段保存完成！\n');

