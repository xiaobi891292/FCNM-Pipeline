%% 第一步 将spm12、dpabi和ROI_ball_gen.m函数（用来画小球）加入到路径中，清除所有环境变量
% spm12、dpabi和ROI_ball_gen.m函数自己添加
clear,clc

%% 第二步 读取每个独立研究的基本信息及抬头
%一般默认我们下载了所有纳入研究的PDF文献，每篇文献建议结构为 P + 编号 + 作者 + 发表年份，例如第一篇文献为P01Li2017
%如果没有下载全所有的PDF文献，缺失的文献可以自己手动创建一个随意的PDF文件，我们这里只是需要读取每个文献的基本信息及抬头

path = 'C:\Users\HP\Desktop\FCNM';%路径需要修改，这里为我们这个项目的所有文件存放的主文件夹路径，例如‘疾病_Network_Mapping’疾病网络映射，按照自己电脑上的位置进行修改
mkdir([path,filesep,'Articles_Included']);%新建Articles_Included文件夹，将纳入的所有研究的PDF文件放在里面
Articles_path = [path,filesep,'Articles_Included'];
File = dir(fullfile(Articles_path,'*.pdf'));%读取Articles_Included所有的PDF文件，即所有研究，后续（end-4）即为得到除'.pdf'的文件名
Filename ={File.name};
[~,col]=size(Filename);
%% 第三步 前一步读取信息后建立所有文章坐标所需要的excel表格，之后手动将所有文章对应坐标填入对应表格

mkdir([path,filesep,'Articles_Included_Excel']);%建立Articles_Included_Excel的新文件夹
cd([path,filesep,'Articles_Included_Excel']);%进入该文件夹

for i = 1:col%这里是把每个研究建立了一个excel表格，需要之后手动将坐标填入到excel后并且保存，在excel文档的D列如果又多个ROI结果可以将表格下来自动填充
    filename=char(Filename(i));
    xlswrite([filename(1:end-4),'.xlsx'],cellstr([filename(1:end-4),'_ROI01']),'sheet1','D1')
end

%% 第四步 根据每篇研究的ROI生成小球，并且将同一个研究中的小球合并

[row,col]=size(Filename);
for i = 1:col
    filename=char(Filename(i));
    radius_Seeds_Excel = [path,'\4mm_Seeds_Excel\'];%这里注意一下利用不同半径生成小球记得修改半径大小，这里是4mm
    mkdir([ radius_Seeds_Excel, filename(1:end-4)])%创建每一篇文章所需要的文件夹
    cd ([radius_Seeds_Excel, filename(1:end-4)]);
    mkdir ROI_Seeds
    mkdir(['onesample_',filename(1:end-4)])
    mkdir(['zFC_',filename(1:end-4)])
    %画每个独立的ROI小球
    [coord, ROIs]=xlsread([path,filesep,'Articles_Included_Excel',filesep,filename(1:end-4),'.xlsx']);%读取excel文件里面的坐标
    Reference_image_path = 'C:\Users\HP\Desktop\FCNM\Code';%这里路径需要修改，画ROI小球的时候需要找一个参考文件，这个参考文件的分辨率要和分析的所有被试图像的分辨率要一致
    ROI_ball_gen(coord,ROIs,[Reference_image_path,filesep,'BrainMask_mm.nii'],4); %BrainMask_mm.nii为定义ROI分辨率所需图像；4为定义小球半径4mm；
  
    %将每一篇研究的独立的ROI小球合并成大的一个mask
    Combine_file={};
    for j = 1:length(ROIs)
        combine_file = [radius_Seeds_Excel,filename(1:end-4),'\',filename(1:end-4),'_ROI',num2str(j,'%02d'),'.nii,1'];
        Combine_file=[Combine_file;{combine_file}];
    end
    Combine_ROI=[];
    for k = 1:length(ROIs)
        combine_ROI=['i',int2str(k)];
        Combine_ROI=[Combine_ROI,'+',combine_ROI];
        Combine_ROIs=Combine_ROI(2:end);
    end
    
    jobs{1}.spm.util.imcalc.input = Combine_file;
    jobs{1}.spm.util.imcalc.output = [filename(1:end-4),'_Seeds'];
    jobs{1}.spm.util.imcalc.outdir = {[radius_Seeds_Excel,filename(1:end-4),'\ROI_Seeds']};
    jobs{1}.spm.util.imcalc.expression = Combine_ROIs;
    jobs{1}.spm.util.imcalc.var = struct('name', {}, 'value', {});
    jobs{1}.spm.util.imcalc.options.dmtx = 0;
    jobs{1}.spm.util.imcalc.options.mask = 0;
    jobs{1}.spm.util.imcalc.options.interp = 1;
    jobs{1}.spm.util.imcalc.options.dtype = 4;
    spm('defaults', 'FMRI')
    spm_jobman('run', jobs)
    clear jobs
    %使用spm合成Mask并命名
end

%% 第五步 开始用dpabi计算功能连接
working_directory = 'E:\';%首先定义好所有被试在的总文件夹的位置
%这里需要注意，我们需要自己打开dpabi软件手动设置一个参数文件，第一步要调用这个参数，后面的就不用管了
load('C:\Users\HP\Desktop\FCNM\dpabi.mat');%找到这个mat文件并且加载进去
for i = 1:col
    filename=char(Filename(i));
    Cfg.CalFC.ROIDef{1,1}=[radius_Seeds_Excel,filename(1:end-4),'\ROI_Seeds\',filename(1:end-4),'_Seeds.nii'];
    
    AutoDataProcessParameter = Cfg;
    WorkingDir = [];
    SubjectListFile = [];
    IsAllowGUI= [];
    [Error, AutoDataProcessParameter]=DPARSFA_run(AutoDataProcessParameter,WorkingDir,SubjectListFile,IsAllowGUI);%到这一步应该是开始计算功能连接了
    
    file = dir([working_directory,filesep,'Results\','FC_',Cfg.StartingDirName,filesep,'zFC*']);
    
  for j = 1:length(file)
      movefile([working_directory,filesep,'Results\','FC_',Cfg.StartingDirName,filesep,file(j).name],...
       [radius_Seeds_Excel,filename(1:end-4),'\zFC_',filename(1:end-4)]);
  end
   rmdir([working_directory,filesep,'Masks'],'s');
   rmdir([working_directory,filesep,'Results'],'s');%把跑出来的结果复制过后就可以删掉了
   movefile([radius_Seeds_Excel,filename(1:end-4),'\P*'],[radius_Seeds_Excel,filename(1:end-4),'\ROI_Seeds'])%整理一下文件
   
%这里开始计算单样本T检验了
%Till_spmT_0001
    filename=char(Filename(i));
    zFC_namelist = dir([radius_Seeds_Excel,filename(1:end-4),'\zFC_',filename(1:end-4),'\zFC*']);
    len = length(zFC_namelist);
    for j = 1:len
        file_name{j} = [radius_Seeds_Excel,filename(1:end-4),'\zFC_',filename(1:end-4),'\',zFC_namelist(j).name];
    end
    File_name = file_name(1:end)';
  %-----------------------------------------------------------------------  
  %Factorial design specification
  jobs{1}.spm.stats.factorial_design.dir = {[radius_Seeds_Excel,filename(1:end-4),'\onesample_',filename(1:end-4)]};
  jobs{1}.spm.stats.factorial_design.des.t1.scans = File_name;
  jobs{1}.spm.stats.factorial_design.cov = struct('c', {}, 'cname', {}, 'iCFI', {}, 'iCC', {});
  jobs{1}.spm.stats.factorial_design.multi_cov = struct('files', {}, 'iCFI', {}, 'iCC', {});
  jobs{1}.spm.stats.factorial_design.masking.tm.tm_none = 1;
  jobs{1}.spm.stats.factorial_design.masking.im = 1;
  jobs{1}.spm.stats.factorial_design.masking.em = {'C:\Users\HP\Desktop\FCNM\Code\BrainMask_mm.nii,1'};%这里注意，要改成参考的mask在的路径，自己写一下
  jobs{1}.spm.stats.factorial_design.globalc.g_omit = 1;
  jobs{1}.spm.stats.factorial_design.globalm.gmsca.gmsca_no = 1;
  jobs{1}.spm.stats.factorial_design.globalm.glonorm = 1;
  
  spm('defaults', 'FMRI');
  spm_jobman('run', jobs);
  clear jobs
  
  
  jobs{1}.spm.stats.fmri_est.spmmat = {[radius_Seeds_Excel,filename(1:end-4),'\onesample_',filename(1:end-4),'\SPM.mat']};
  jobs{1}.spm.stats.fmri_est.write_residuals = 0;
  jobs{1}.spm.stats.fmri_est.method.Classical = 1;
  
  spm('defaults', 'FMRI');
  spm_jobman('run', jobs);
  clear jobs
  %Model estimation
  
  jobs{1}.spm.stats.con.spmmat = {[radius_Seeds_Excel,filename(1:end-4),'\onesample_',filename(1:end-4),'\SPM.mat']};
  jobs{1}.spm.stats.con.consess{1}.tcon.name = 'onesample';
  jobs{1}.spm.stats.con.consess{1}.tcon.weights = 1;
  jobs{1}.spm.stats.con.consess{1}.tcon.sessrep = 'none';
  jobs{1}.spm.stats.con.delete = 0;
  
  spm('defaults', 'FMRI');
  spm_jobman('run', jobs);
  clear jobs
end

