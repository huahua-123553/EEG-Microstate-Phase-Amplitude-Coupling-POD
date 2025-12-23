clc;
clear;
eeglab nogui;
close all;

% ========== 设置参数 ==========
cut_duration = 200;  % ? 想要截取的时长（单位：秒）

% ========== 设置路径 ==========
ori_path = 'D:\新疆小论文图\石河子源数据\MCI静息态预处理\05ica';  % 原始 .set 文件路径
dir_path = 'C:\Users\Administrator\Desktop\石河子重做实验\02静息态MCI\01切割到200';  % 保存截取后的 .set 文件路径
log_path = fullfile(dir_path, 'cut_log.xlsx');  % Excel日志路径

% ========== 加载文件 ==========
files = dir(fullfile(ori_path, '*.set'));

% 创建输出文件夹（若不存在）
if ~exist(dir_path, 'dir')
    mkdir(dir_path);
end

% 初始化日志表格
file_log = table();

% ========== 循环处理每个文件 ==========
for subj = 1:length(files)
    filename = files(subj).name;
    set_path = fullfile(ori_path, filename);
    
    % 加载 EEG 数据
    EEG = pop_loadset('filename', filename, 'filepath', ori_path);
    
    % 获取原始总时长
    total_time = EEG.xmax;  % 单位为秒
    
    % 截取前 cut_duration 秒（如果总长不够就保留全部）
    if total_time >= cut_duration
        EEG = pop_select(EEG, 'time', [0 cut_duration]);
    end
    
    % 保存处理后的文件（保持原文件名）
    EEG = pop_saveset(EEG, 'filename', filename, 'filepath', dir_path);
    
    % 添加记录
    file_log = [file_log; table({filename}, min(total_time, cut_duration), ...
        'VariableNames', {'FileName', 'FinalDuration'})];
    
    fprintf('Processed: %s, Final Duration: %.1f seconds\n', filename, min(total_time, cut_duration));
end

% 保存日志表格
writetable(file_log, log_path);

fprintf('? 所有文件处理完成，日志已保存至：%s\n', log_path);
