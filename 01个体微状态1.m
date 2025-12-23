

clc;clear;
addpath(genpath('C:\Users\Administrator\Desktop\eeglab_current\eeglab2024.0\plugins\MICROSTATELAB2.1'))
eeglab nogui;close all;
ClustPar.UseAAHC = false;               % true = AAHC, false = kmeans
ClustPar.MinClasses = 4;                % minimum number of clusters to identify
ClustPar.MaxClasses = 6;                % maximum number of clusters to identify
ClustPar.Restarts = 200;                 % number of times kmeans algorithm is restarted (ignored if using AAHC)
ClustPar.MaxMaps = inf;                 % maximum number of data samples to use to identify clusters
ClustPar.GFPPeaks = true;               % whether clustering should be limited to global field power peaks
ClustPar.IgnorePolarity = true;         % whether maps of inverted polarities should be considered part of the same cluster
ClustPar.Normalize = true;              % Set to false if using AAHC

%D:\脑电项目实验数据\2023\7月份包含脑电测谎数据\测谎数据重新预处理\02.5_测谎数据ICA_滤波将被试做错误的进行删除
ori_path = 'E:\ZWH\01yuchuli\07切割600S\';
files =  dir([ori_path,filesep,'*.set']);
%dir_path =  'D:\脑电项目实验数据\2023\7月份包含脑电测谎数据\测谎数据重新预处理\03_进行提取试次\诚实';
%dir_path =  'D:\脑电项目实验数据\2023\7月份包含脑电测谎数据\测谎数据重新预处理\04_参考电极的选取\04_01全脑平均参考\说谎';
dir_path =  'C:\Users\Administrator\Desktop\微状态处理\个体微状态\';
% folders = {'A组','B组','C组'};
folders = {'F','Z'};
for fold = 1:length(folders)

    ori_path_fold = [ori_path,filesep,folders{fold}];
    dir_path_fold = [dir_path,filesep,folders{fold}];
    files =  dir([ori_path_fold ,filesep,'*.set']);
    if ~exist(dir_path_fold,'dir')
        mkdir(dir_path_fold)
    end
    for subj = 1:length(files)
        filename =  files(subj).name;

    

        EEG = pop_loadset('filename',filename,'filepath',ori_path_fold );
        %          EEG = pop_resample( EEG, 250);%更改采样率
         % EEG = eeg_epoch2continuous(EEG);
        save_path_name = [dir_path_fold,filesep,filename(1:end-4)];
        EEG = pop_FindMSMaps(EEG,1, 'ClustPar', ClustPar);%这个函数作了修改只对当前的EEG结构体进行个体分析
        EEG.setname = filename;
        EEG = pop_saveset( EEG, 'filename',filename,'filepath',dir_path_fold);


    end
end