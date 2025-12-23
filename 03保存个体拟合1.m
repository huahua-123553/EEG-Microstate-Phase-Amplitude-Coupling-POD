savepath= 'C:\Users\Administrator\Desktop\微状态处理\04反向拟合';
cd(savepath);

for i=1:length(ALLEEG)  % Loading datasets in EEGLAB
%     EEG = pop_loadset('filename', EEGFiles(i).name, 'filepath', EEGdir);
%     EEG = pop_select(EEG, 'trial', 1:50);  % pop_select说明。等号左边不要用OUTEEG。前后都用EEG。
%     [ALLEEG, EEG, CURRENTSET] = eeg_store( ALLEEG, EEG, 0 );
% setname = ALLEEG(i).setname;
setname = ALLEEG(i).filename;
EEG = pop_saveset( ALLEEG(i), 'filename',[setname(1:end-4),'.set'],'filepath',savepath);
%     save([savepath,filesep,EEGFiles(i).name],'EEG');
end