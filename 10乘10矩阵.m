clc; clear;

input_folder = 'E:\ZWH\微状态处理\2s0.5步长pac结果\D'; % PAC 文件夹
output_folder = 'E:\ZWH\微状态处理\2S的大矩阵\D\POD'; % 输出文件夹
mkdir(output_folder);

bands = {'Delta_Alpha','Delta_Beta','Theta_Alpha','Theta_Beta'};
connections = { ...
    'Frontal_to_Frontal','Frontal_to_Central','Frontal_to_Parietal','Frontal_to_Occipital','Frontal_to_Temporal', ...
    'Central_to_Frontal','Central_to_Central','Central_to_Parietal','Central_to_Occipital','Central_to_Temporal', ...
    'Parietal_to_Frontal','Parietal_to_Central','Parietal_to_Parietal','Parietal_to_Occipital','Parietal_to_Temporal', ...
    'Occipital_to_Frontal','Occipital_to_Central','Occipital_to_Parietal','Occipital_to_Occipital','Occipital_to_Temporal', ...
    'Temporal_to_Frontal','Temporal_to_Central','Temporal_to_Parietal','Temporal_to_Occipital','Temporal_to_Temporal' ...
};

files = dir(fullfile(input_folder, '*.mat'));
nFiles = length(files);
fprintf('发现 %d 个 PAC 文件。\n', nFiles);

for f = 1:nFiles
    filePath = fullfile(files(f).folder, files(f).name);
    S = load(filePath);

    if isfield(S, 'PAC_result')
        PAC = S.PAC_result;
    elseif isfield(S, 'dataStruct') && isfield(S.dataStruct, 'PAC_result')
        PAC = S.dataStruct.PAC_result;
    else
        warning('文件 %s 不包含 PAC_result，跳过', files(f).name);
        continue;
    end

    nTime = length(PAC.(bands{1}).(connections{1})); % 1×36

    for t = 1:nTime
        % 创建 10×10 大矩阵
        bigMat = zeros(10,10);
        % 左上角 Delta_Alpha
        idx = 0;
        mat_temp = zeros(5,5);
        for i = 1:5
            for j = 1:5
                idx = idx + 1;
                mat_temp(i,j) = PAC.Delta_Alpha.(connections{idx})(t);
            end
        end
        bigMat(1:5,1:5) = mat_temp;

        % 右上角 Delta_Beta
        idx = 0;
        mat_temp = zeros(5,5);
        for i = 1:5
            for j = 1:5
                idx = idx + 1;
                mat_temp(i,j) = PAC.Delta_Beta.(connections{idx})(t);
            end
        end
        bigMat(1:5,6:10) = mat_temp;

        % 左下角 Theta_Alpha
        idx = 0;
        mat_temp = zeros(5,5);
        for i = 1:5
            for j = 1:5
                idx = idx + 1;
                mat_temp(i,j) = PAC.Theta_Alpha.(connections{idx})(t);
            end
        end
        bigMat(6:10,1:5) = mat_temp;

        % 右下角 Theta_Beta
        idx = 0;
        mat_temp = zeros(5,5);
        for i = 1:5
            for j = 1:5
                idx = idx + 1;
                mat_temp(i,j) = PAC.Theta_Beta.(connections{idx})(t);
            end
        end
        bigMat(6:10,6:10) = mat_temp;

        % 保存
        [~, name, ~] = fileparts(files(f).name);
        save_name = fullfile(output_folder, sprintf('%s_time%02d.mat', name, t));
        save(save_name, 'bigMat');
    end
    fprintf('文件 %s 已拆分为 %d 个大矩阵 mat 文件\n', files(f).name, nTime);
end

fprintf('✅ 所有文件处理完成，结果保存在: %s\n', output_folder);
