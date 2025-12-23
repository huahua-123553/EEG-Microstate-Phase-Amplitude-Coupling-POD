%%
clc; clear;
eeglab nogui; close all;

% === 固定路径 ===
ori_path = 'C:\Users\Administrator\Desktop\微状态处理\04反向拟合';
dir_path = 'C:\Users\Administrator\Desktop\微状态处理\05提取时间序列';

% 获取该路径下所有 .set 文件
files = dir(fullfile(ori_path, '*.set'));
if ~exist(dir_path, 'dir')
    mkdir(dir_path)
end

for subj = 1:length(files)
    filename = files(subj).name;
    EEG = pop_loadset('filename', filename, 'filepath', ori_path);
    
    % 获取微状态分类结果
    data = EEG.msinfo.MSStats(4).MSClass; % 微状态分类数据
    
    for i = 1:4
        % 找到属于第i类微状态的时间点索引
        indices = find(data == i);
        
        if ~isempty(indices)
            % 提取对应时间点的EEG数据
            EEG_microstate = EEG;
            EEG_microstate.data = EEG.data(:, indices);
            EEG_microstate.pnts = length(indices);
            EEG_microstate.times = EEG.times(indices);
            
            % 清空事件信息（如果存在）
            if isfield(EEG_microstate, 'event') && ~isempty(EEG_microstate.event)
                EEG_microstate.event = [];
            end
            
            % 创建微状态类别文件夹
            zuhewenjianjia = fullfile(dir_path, num2str(i));
            if ~exist(zuhewenjianjia, 'dir')
                mkdir(zuhewenjianjia)
            end
            
            % 保存为 .set 文件
            wenjianming = [filename(1:end-4), '_microstate', num2str(i)];
            EEG_microstate = pop_saveset(EEG_microstate, 'filename', [wenjianming, '.set'], 'filepath', zuhewenjianjia);
            
            fprintf('已保存: %s\n', fullfile(zuhewenjianjia, [wenjianming, '.set']));
        else
            fprintf('被试 %s 的微状态类别 %d 没有数据\n', filename(1:end-4), i);
        end
    end
end

cd(dir_path);
fprintf('所有数据处理完成！\n');

