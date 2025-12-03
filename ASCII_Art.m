clear; clc; clf; close all;

Pic2Ascii('赫敏.jpg','test',"html",300,"auto","more");

%% 主函数: Picture to ASCII Art
function Pic2Ascii(Picname,Filename,Fileformat,sizecol,Picstyle,Asciistyle)
% Picname    - 输入的文件名 - Eg.'intput.jpg'
% Filename   - 输出的文件名 - Eg.'output'
% Fileformat - 输出的拓展名 - {"txt","html"}
% sizecol    - 字符画的宽度 - Eg.256
% Picstyle   - 原图片预处理 - {"auto"📷,"manual"🎨,""❌}
% Asciistyle - 字符种类数量 - {"more","less"}

% === 第1步: 原始图片输入✅
info=imfinfo(Picname);                                                     % 读取图像信息
fprintf('图像路径: %s\n',info.Filename);
fprintf('图像格式: %s\n',info.Format);
fprintf('图像尺寸: %d x %d\n',info.Width,info.Height);
fprintf('颜色类型: %s\n',info.ColorType);
fprintf('位深度: %d\n',info.BitDepth);

[img,map]=imread(Picname);                                                 % 读入原始图片
if isempty(map)                                                            % 判断图像类型
    if strcmp(info.ColorType,'grayscale')
        fprintf('这是一个灰度图像\n');
        OriPic=cat(3,img,img,img);                                         % 将灰度图像复制为三通道格式
        fprintf('已将单通道灰度图像复制为三通道伪灰度图像...\n');
    else
        fprintf('这是一个RGB图像\n');
        OriPic=img;                                                        % 将RGB图像存储为三维矩阵(高×宽×3通道RGB)
    end
else
    fprintf('这是一个索引图像\n');
    indexed_img=img;
    colormap_data=map;
    OriPic=ind2rgb(indexed_img,colormap_data);                             % 将索引图像转换为RGB图像并储存
    fprintf('已将索引图像转换为RGB图像...\n');
end

% === 第2步: 调整图片尺寸✅
tempcol=size(OriPic,2);                                                    % 获取原始图片的宽度(列数)
tempmul=sizecol/tempcol;                                                   % 计算缩放比例
GraPic=imresize(OriPic,tempmul,"nearest");                                 % 最近邻插值法按比例缩放图片
GraPic=im2double(GraPic);                                                  % 🔧改用double型确保精度

figure(1); hold on;
if Fileformat=="txt"
    subplot(1,3,1); imshow(GraPic); title('原图');
    subplot(1,3,2); imshow(rgb2gray(GraPic)); title('原图的灰度图');
elseif Fileformat=="html"
    subplot(1,2,1); imshow(GraPic); title('原图');
end

% === 第3步: 原图片预处理✅
if Picstyle=="auto"
    fprintf('采用预设方案对图像进行预处理...\n');

    if Fileformat=="txt"

        % fprintf('图像取反...\n');
        % GraPic=1-GraPic;

        fprintf('自适应中值滤波(5)...\n');
        Smax=5; for i=1:3; GraPic(:,:,i)=adpmedian(GraPic(:,:,i),Smax); end

        fprintf('直方图均衡...\n');
        GraPic=histeq(uint8(GraPic*255),256);
        GraPic=im2double(GraPic);

        % fprintf('开运算(1)...\n'); % 静物特化
        % GraPic=imopen(GraPic,strel('disk',1));

        fprintf('拉普拉斯滤波器锐化(1.0)...\n');
        lapmask=fspecial("laplacian",0);
        GraPic=GraPic-1.0*imfilter(GraPic,lapmask,"replicate");
        GraPic=max(0,min(1,GraPic));

        % fprintf('引导滤波(1)...\n'); % 静物特化,可取代开运算+拉普拉斯滤波器
        % GraPic=imguidedfilter(GraPic,...
        %     'NeighborhoodSize',[1 1],'DegreeOfSmoothing',0.01);

        fprintf('强度拉伸...\n');
        GraPic=imadjust(GraPic,stretchlim(OriPic),[0 1],1);

        fprintf('颜色量化(32)...\n');
        [indexed_img,colormap_data]=rgb2ind(GraPic,32,'dither');
        GraPic=ind2rgb(indexed_img,colormap_data);

    elseif Fileformat=="html"

        fprintf('对比度微调...\n');
        GraPic=imadjust(GraPic,[0.02 0.98],[0 1],1);

        fprintf('饱和度增强(1.2)...\n');
        hsvPic=rgb2hsv(GraPic);
        hsvPic(:,:,2)=min(1,max(0,1.2*hsvPic(:,:,2)));
        hsvPic(:,:,3)=min(1,max(0,1.2*hsvPic(:,:,3)));
        GraPic=hsv2rgb(hsvPic);

        fprintf('拉普拉斯滤波器锐化(0.5)...\n');
        lapmask=fspecial("laplacian",0);
        GraPic=GraPic-0.5*imfilter(GraPic,lapmask,"replicate");
        GraPic=max(0,min(1,GraPic));

    end

elseif Picstyle=="manual"
    fprintf('采用自定义方案对图像进行预处理...\n');

    Invert=input('图像取反? (1-是, 0-跳过): ',"s");
    if Invert=="1"
        GraPic=1-GraPic;                                                   % 图像取反(负片效果)
    end

    Denoise=input('去噪? (1-中值, 2-自适应, 3-高斯, 4-双边, 0-跳过): ',"s");
    if Denoise=="1"
        fsize=input('窗口大小: ');
        for i=1:3
            GraPic(:,:,i)=medfilt2(GraPic(:,:,i),...
                [fsize fsize],"symmetric");                                % 中值滤波(椒盐噪声),窗口大小{3/5/7},推荐3⚠️
        end
    elseif Denoise=="2"
        Smax=5;
        for i=1:3
            GraPic(:,:,i)=adpmedian(GraPic(:,:,i),Smax);                   % 自适应中值滤波(椒盐噪声),Smax>1的奇数⚠️
        end
    elseif Denoise=="3"
        sigma=input('标准差: ');
        GraPic=imgaussfilt(GraPic,sigma);                                  % 轻微高斯滤波(整体模糊噪声),标准差[0,+),推荐0.5
    elseif Denoise=="4"
        GraPic=imbilatfilt(GraPic);                                        % 双边滤波(保留边缘)
    end

    Contrast=input('对比度? (1-直方图均衡, 2-伽马校正, 3-线性, 0-跳过): ',"s");
    if Contrast=="1"
        GraPic=histeq(uint8(GraPic*255),256);                              % 直方图均衡增强对比度
        GraPic=im2double(GraPic);
    elseif Contrast=="2"
        gamma=input('伽马值: ');
        GraPic=imadjust(GraPic,[],[],gamma);                               % 伽马校正,<1变亮,>1变暗,[0,+),推荐[0.7,1.3]
    elseif Contrast=="3"
        contrast=input('对比度系数: ');
        GraPic=contrast*(GraPic-0.5)+0.5;                                  % 线性调整,乘调整因子,[0,+),推荐[0.5,1.5]
        GraPic=max(0,min(1,GraPic));
    end

    Saturate=input('饱和度? (1-是, 0-跳过): ',"s");
    if Saturate=="1"
        saturation=input('饱和度系数: ');
        hsvPic=rgb2hsv(GraPic);                                            % 将RGB图像转换为HSV颜色空间
        hsvPic(:,:,2)=min(1,max(0,saturation*hsvPic(:,:,2)));              % 饱和度调整(第2通道),<1降低,>1增加,推荐[0.5,1.5]
        if saturation>1, brightness=1.2;
        elseif saturation<1, brightness=0.8;
        else, brightness=1.0;
        end
        hsvPic(:,:,3)=min(1,max(0,brightness*hsvPic(:,:,3)));              % 亮度微调(第3通道)
        GraPic=hsv2rgb(hsvPic);                                            % 将HSV颜色空间转换回RGB图像
    end

    Morphology=input('形态学运算? (1-开运算, 2-闭运算, 0-跳过): ',"s");
    if Morphology=="1"
        sesize=input('结构元素尺寸: ');
        se=strel('disk',sesize); GraPic=imopen(GraPic,se);                 % 创建盘形结构元素,执行开运算,消除细小对象,推荐[1,3]
    elseif Morphology=="2"
        sesize=input('结构元素尺寸: ');
        se=strel('disk',sesize); GraPic=imclose(GraPic,se);                % 创建盘形结构元素,执行闭运算,连接邻近对象,推荐[1,3]
    end

    Sharpen=input('锐化? (1-拉普拉斯, 2-unsharp mask, 0-跳过): ',"s");
    if Sharpen=="1"
        sharpen=input('锐化强度: ');
        lapmask=fspecial("laplacian",0);                                   % 创建预定义的二维滤波器
        GraPic=GraPic-sharpen*imfilter(GraPic,lapmask,"replicate");        % 拉普拉斯滤波器锐化,推荐[0.0,1.5]
        GraPic=max(0,min(1,GraPic));
    elseif Sharpen=="2"
        sharpen=input('锐化强度= ');
        GraPic=imsharpen(GraPic,...
            "Radius",1.5,...                                               % 高斯低通滤波器的标准偏差,值越大锐化区域越宽
            "Amount",sharpen,...                                           % 锐化效果的强度,[0,+),推荐[0.0,1.5]
            "Threshold",0.1);                                              % 判定边缘像素的最小对比度阈值,只锐化高于此值的边缘,[0,1]
    end

    Stretch=input('强度拉伸? (1-基于原图, 2-基于当前, 0-跳过): ',"s");
    if Stretch=="1"
        GraPic=imadjust(GraPic,stretchlim(OriPic,0.01),[0 1],1);           % 调整图像强度值,忽略1%极端像素
    elseif Stretch=="2"
        GraPic=imadjust(GraPic,stretchlim(GraPic,0.01),[0 1],1);           % 调整图像强度值,忽略1%极端像素
    end

    Quantize=input('颜色量化? (1-是, 0-跳过): ',"s");
    if Quantize=="1"
        num_color=input('颜色数量= ');
        [indexed_img,colormap_data]=rgb2ind(GraPic,num_color,'dither');    % 最小方差量化法减少颜色的数量并加入抖动,推荐[16,64]
        GraPic=ind2rgb(indexed_img,colormap_data);
    end

end

% === 第4步: 保存彩色图用于HTML输出,然后转换为灰度图✅
GraPic_color=GraPic;                                                       % 保存预处理后的彩色图(用于HTML)🆕
GraPic_gray=rgb2gray(GraPic);                                              % 将RGB图像转换为灰度图(sum(GraPic,3)./3❌)

if Fileformat=="txt"
    subplot(1,3,3); imshow(GraPic_gray); title('预处理后的灰度图');
elseif Fileformat=="html"
    subplot(1,2,2); imshow(GraPic_color); title('预处理后的彩色图');
end

origin=rgb2gray(im2double(imresize(OriPic,tempmul,"nearest")));            % 用于参考的图像
[D,R,C,P,S]=evaluate(origin,GraPic_gray);                                  % 预处理图像客观评价
fprintf('D: %.4f, R: %.4f, C: %.4f, PSNR: %.4f, SSIM: %.4f\n',D,R,C,P,S);

% === 第5步: 建立灰度到字符的映射✅
if Asciistyle=="less"
    FillChar_1='$W&@E#8}]=+;;,,..  ';
    if Fileformat=="txt"
        FillChar_2=["！","？"];
    elseif Fileformat=="html"
        FillChar_2=["$","W","&","@","E","#","8","}","]","=","+",";",",","."," "];
    end
elseif Asciistyle=="more"
    if Fileformat=="txt"
        FillChar_1='躝韊矚飅矙蠨雦蠾鑘轥轥驑钄钃隬韈驌騙顨闘飀靂赙駰駎韂騲顤飕騻畹階隞M骫駘禧蜈鎡飔%蛲靔頄搿N蛏焖楂聍柘柩矧宕長怩闫釸饨袷叩佚5忌迲玄C彐引无Y仔玎氿q爿川必不/众玍门}刁王寸疒江兰立y亡广ど辷人ベ廴ソと乛ン辶∵︷゛﹨灬﹣丶﹒ ';
        FillChar_2=["M","%","N","5","C","Y","q","/","}","y"," "];
    elseif Fileformat=="html"
        FillChar_1='躝韊矚飅矙蠨雦蠾鑘轥轥驑钄钃隬韈驌騙顨闘飀靂赙駰駎韂騲顤飕騻畹階隞骫駘禧蜈鎡飔蛲靔頄搿蛏焖楂聍柘柩矧宕長怩闫釸饨袷叩佚忌迲玄彐引无仔玎氿爿川必不众玍门刁王寸疒江兰立亡广ど辷人ベ廴ソと乛ン辶∵︷゛﹨灬﹣丶﹒';
        FillChar_2=["！","？"];
    end
end
FillChar_Len=length(FillChar_1);                                           % 获取字符集的长度(共有多少个字符)
GraPic_index=GraPic_gray;                                                  % 保存灰度图副本(用于索引)🆕
if any(GraPic_index>1)
    GraPic_index=GraPic_index./255;                                        % 将[0,255]范围的灰度值归一化至[0,1]
end
GraPic_index=floor(GraPic_index./(1/(FillChar_Len-1)))+1;                  % 建立灰度值到字符索引的映射

% === 第6步: 生成TXT字符画✅
if Fileformat=="txt"
    StrPic='';
    for i=1:size(GraPic_index,1)                                           % 遍历每一行(图片的高度)
        templine='';                                                       % 临时存储当前行的字符串
        for j=1:size(GraPic_index,2)                                       % 遍历每一列(图片的宽度)
            currChar=FillChar_1(GraPic_index(i,j));                        % 用字符替换每个像素
            if ismember(string(currChar),FillChar_2)                       % 判断当前字符是否为半角字符
                templine=[templine,currChar,currChar];                     % 如果是半角字符,连续添加两次到当前行
            else
                templine=[templine,currChar];                              % 如果是全角字符,添加一次到当前行
            end
        end
        StrPic=[StrPic,templine,newline];                                  % 将当前行添加到整个字符画中
    end
    Filename_txt=[Filename,'.txt'];
    writematrix(StrPic,Filename_txt,"delimiter","tab");
    fprintf('TXT字符画已生成: %s\n',Filename_txt);
end

% === 第7步: 生成HTML彩色字符画🆕
if Fileformat=="html"
    Filename_html=[Filename,'.html'];

    CSS=input('CSS类颜色复用? (1-是, 0-跳过): ',"s");
    if CSS=="1"
        numColors=input('色彩数量: ');
    else
        numColors="all";
    end                                                                    % CSS类颜色量化,压缩文件体积

    generateColoredHTML(GraPic_index,GraPic_color,FillChar_1,FillChar_2,Filename_html,numColors);
end

end

%% 自适应中值滤波✅
function f = adpmedian(g,Smax)
% ADPMEDIAN Parform adaptive median filtering.
%   F = ADPMEDIAN(G,SMAX) performs adaptive median filtering of image G.
%   The median filter starts at size 3-by-3 and iterates up to size SMAX-by-SMAX.
%   SMAX must be an odd integer greater than 1.
if (Smax<=1) || (Smax/2==round(Smax/2)) || (Smax~=round(Smax))
    error('SMAX must be an odd integer > 1.')
end
% [M,N] = size(g);
% Initial setup.
f = g;
f(:) = 0;
alreadyProcessed = false(size(g));
% Begin filtering.
for k = 3:2:Smax
    zmin = ordfilt2(g,1,ones(k,k),"symmetric");
    zmax = ordfilt2(g,k*k,ones(k,k),"symmetric");
    zmed = medfilt2(g,[k k],"symmetric");
    processUsingLevelB = (zmed>zmin) & (zmax>zmed) & (~alreadyProcessed);
    zB = (g>zmin) & (zmax>g);
    outputZxy = processUsingLevelB & zB;
    outputZmed = processUsingLevelB & ~zB;
    f(outputZxy) = g(outputZxy);
    f(outputZmed) = zmed(outputZmed);
    alreadyProcessed = alreadyProcessed | processUsingLevelB;
    if all(alreadyProcessed(:))
        break;
    end
end
% Output zmed for any remaining unprocessed pixels.
% Note that this zmed was computed using a window of size Smax-by-Smax,
% which is the final value of k in the loop.
f(~alreadyProcessed) = zmed(~alreadyProcessed);
end

%% 图像客观评价✅
function [d,r,c,p,s]=evaluate(origin,reconstruction)
I=double(origin);
R=double(reconstruction);

[row,col]=size(I);
average_I=sum(sum(I))/(row*col);
average_R=sum(sum(R))/(row*col);

I_sub_R=I-R;
I_sub_ave=I-average_I;
R_sub_ave=R-average_R;

d=sqrt(sum(sum(I_sub_R.*I_sub_R))/sum(sum(I_sub_ave.*I_sub_ave)));         % D,归一化均方距离判据
r=sum(sum(abs(I_sub_R)))/sum(sum(abs(I)));                                 % R,归一化平均绝对距离判据
c=abs(sum(sum(I_sub_ave.*R_sub_ave))/...
    sqrt(sum(sum(I_sub_ave.*I_sub_ave))*sum(sum(R_sub_ave.*R_sub_ave))));  % C,标准化协方差相关系数

p=psnr(reconstruction,origin);                                             % 峰值信噪比
s=ssim(reconstruction,origin);                                             % 结构相似性
end

%% 生成HTML彩色字符画🆕
function generateColoredHTML(GraPic_index,GraPic_color,FillChar_1,FillChar_2,fileName,numColors)
% GraPic_index - 灰度索引图(用于选择字符)
% GraPic_color - 彩色图(用于提取颜色)
% FillChar_1   - 字符集
% FillChar_2   - 半角字符列表
% fileName     - 输出文件名
% numColors    - 颜色模式: "all"=原色彩, 数字=量化颜色数量

[rows,cols]=size(GraPic_index);

% 判断颜色模式
if isstring(numColors) || ischar(numColors)
    useFullColor=(lower(string(numColors))=="all");
else
    useFullColor=false;
end

% 根据模式准备颜色数据
if useFullColor
    % 原色彩模式:直接提取RGB
    R=uint8(GraPic_color(:,:,1)*255);
    G=uint8(GraPic_color(:,:,2)*255);
    B=uint8(GraPic_color(:,:,3)*255);
    cssClasses='';
    colorMode='原色彩';
else
    % CSS类模式:颜色量化
    [indexed,cmap]=rgb2ind(GraPic_color,numColors,'nodither');
    cmap=uint8(cmap*255);

    % 生成CSS类
    cssClasses='';
    for i=1:size(cmap,1)
        cssClasses=sprintf('%s.c%d{color:rgb(%d,%d,%d)}\n',...
            cssClasses,i-1,cmap(i,1),cmap(i,2),cmap(i,3));
    end
    colorMode=sprintf('CSS类%d色量化',numColors);
end

% 获取字符矩阵
charMatrix=FillChar_1(GraPic_index);

% HTML头部
htmlHead=sprintf(['<!DOCTYPE html>\n'...
    '<html>\n'...
    '<head>\n'...
    '<meta charset="UTF-8">\n'...
    '<title>ASCII Art - 彩色字符画</title>\n'...
    '<style>\n'...
    'body {\n'...
    '    background-color: #ffffff;\n'...
    '    display: flex;\n'...
    '    justify-content: center;\n'...
    '    align-items: center;\n'...
    '    min-height: 100vh;\n'...
    '    margin: 0;\n'...
    '    padding: 20px;\n'...
    '    box-sizing: border-box;\n'...
    '}\n'...
    'pre {\n'...
    '    font-family: "Courier New", "SimSun", monospace;\n'...
    '    font-size: 5px;\n'...
    '    line-height: 5px;\n'...
    '    letter-spacing: 0px;\n'...
    '    white-space: pre;\n'...
    '}\n'...
    '%s'...
    '</style>\n'...
    '</head>\n'...
    '<body>\n'...
    '<pre>\n'],cssClasses);

% 构建HTML内容
htmlLines=cell(rows,1);
for i=1:rows
    lineContent='';
    for j=1:cols
        currChar=charMatrix(i,j);

        % 处理HTML特殊字符
        if currChar==' '
            displayChar='&nbsp;';
        elseif currChar=='<'
            displayChar='&lt;';
        elseif currChar=='>'
            displayChar='&gt;';
        elseif currChar=='&'
            displayChar='&amp;';
        else
            displayChar=currChar;
        end

        % 半角字符重复
        if ismember(string(currChar),FillChar_2)
            displayChar=[displayChar,displayChar];
        end

        % 根据模式生成span
        if useFullColor
            % 原色彩:内联样式
            lineContent=sprintf('%s<span style="color:rgb(%d,%d,%d)">%s</span>',...
                lineContent,R(i,j),G(i,j),B(i,j),displayChar);
        else
            % CSS类模式
            lineContent=sprintf('%s<span class="c%d">%s</span>',...
                lineContent,indexed(i,j),displayChar);
        end
    end
    htmlLines{i}=lineContent;
end

% HTML尾部(含缩放脚本)
htmlFoot=['</pre>'...
    '<script>\n'...
    'document.addEventListener("wheel", function(e) {\n'...
    '    if (e.ctrlKey) {\n'...
    '        e.preventDefault();\n'...
    '        let pre = document.querySelector("pre");\n'...
    '        let size = parseFloat(getComputedStyle(pre).fontSize);\n'...
    '        size = Math.max(1, Math.min(20, size - e.deltaY * 0.01));\n'...
    '        pre.style.fontSize = size + "px";\n'...
    '        pre.style.lineHeight = size + "px";\n'...
    '    }\n'...
    '}, {passive: false});\n'...
    '</script>'...
    '</body>'...
    '</html>'];

% 写入文件
fid=fopen(fileName,'w','n','UTF-8');
fprintf(fid,'%s',htmlHead);
for i=1:rows
    fprintf(fid,'%s\n',htmlLines{i});
end
fprintf(fid,'%s',htmlFoot);
fclose(fid);

% 计算并显示文件大小
fileInfo=dir(fileName);
if fileInfo.bytes>=1024*1024
    fileSizeStr=sprintf('%.2f MB',fileInfo.bytes/1024/1024);
else
    fileSizeStr=sprintf('%.1f KB',fileInfo.bytes/1024);
end
fprintf('HTML彩色字符画已生成: %s (%s, %s)\n',fileName,fileSizeStr,colorMode);
end

%% 代码备份

% %% 实时预览功能⚠️
% preview=input('  预览效果? (y/n): ',"s");
% if preview=="y"
%     figure('Name','去噪效果预览');
%     subplot(1,2,1); imshow(im2double(OriPic)); title('原图');
%     subplot(1,2,2); imshow(GraPic); title('去噪后');
%     pause(2); close;
% end

% %% HTML尾部(含缩放脚本)
% htmlFoot=['</pre>\n'...
%     '<script>\n'...
%     'document.addEventListener("wheel", function(e) {\n'...
%     '    if (e.ctrlKey) {\n'...
%     '        e.preventDefault();\n'...
%     '        let pre = document.querySelector("pre");\n'...
%     '        let size = parseFloat(getComputedStyle(pre).fontSize);\n'...
%     '        size = Math.max(1, Math.min(20, size - e.deltaY * 0.01));\n'...
%     '        pre.style.fontSize = size + "px";\n'...
%     '        pre.style.lineHeight = size + "px";\n'...
%     '    }\n'...
%     '}, {passive: false});\n'...
%     '</script>\n'...
%     '</body>\n'...
%     '</html>'];