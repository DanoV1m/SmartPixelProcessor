function fig = SmartPixelFilterLab()
% Native MATLAB workspace for a controlled denoising comparison.
% Run addpath('src'); lab = SmartPixelFilterLab();
aqua = [0.88 0.95 0.96]; ink = [0.10 0.17 0.20]; gold = [0.96 0.68 0.13];
fig = uifigure('Name','SmartPixelProcessor | Filter Comparison', ...
    'Position',[90 60 1180 840],'Visible','off', ...
    'AutoResizeChildren','off','Color',aqua);
viewport = uipanel(fig,'BorderType','none','BackgroundColor',aqua);
root = uigridlayout(viewport,[5 1],'Tag','FilterStudyWorkspace', ...
    'Scrollable','on','Padding',[14 12 14 12],'RowSpacing',10, ...
    'BackgroundColor',aqua);

header = uigridlayout(root,[2 3],'RowHeight',{27,34}, ...
    'ColumnWidth',{'1x','1x','1x'},'RowSpacing',6,'Padding',[0 0 0 0], ...
    'BackgroundColor',aqua);
header.Layout.Row = 1;
heading = uilabel(header,'Text','FILTER COMPARISON LAB','FontSize',17, ...
    'FontWeight','bold','FontColor',ink);
place(heading,1,[1 3]);
useSample = uibutton(header,'Text','Built-in Sample','ButtonPushedFcn',@setSample);
place(useSample,2,1);
choose = uibutton(header,'Text','Load Reference','ButtonPushedFcn',@chooseReference);
place(choose,2,2);
run = uibutton(header,'Text','Run Comparison','FontWeight','bold', ...
    'BackgroundColor',gold,'FontColor',ink,'ButtonPushedFcn',@runStudy);
place(run,2,3);

controls = uigridlayout(root,[2 3],'RowHeight',{19,28},'RowSpacing',4, ...
    'Padding',[0 0 0 0],'BackgroundColor',aqua);
controls.Layout.Row = 2;
noiseLabel = uilabel(controls,'Text','Noise model','FontWeight','bold','FontColor',ink);
place(noiseLabel,1,1);
strengthLabel = uilabel(controls,'Text','Noise strength','FontWeight','bold','FontColor',ink);
place(strengthLabel,1,2);
seedLabel = uilabel(controls,'Text','Random seed','FontWeight','bold','FontColor',ink);
place(seedLabel,1,3);
noise = uidropdown(controls,'Items',{'Salt and pepper','Gaussian'}, ...
    'ItemsData',{'impulse','gaussian'},'Value','impulse', ...
    'Tag','FilterStudyNoise','ValueChangedFcn',@changeNoise);
place(noise,2,1);
strength = uispinner(controls,'Limits',[0 40],'Step',1,'Value',12, ...
    'Tag','FilterStudyStrength','ValueChangedFcn',@runStudy);
place(strength,2,2);
seed = uispinner(controls,'Limits',[0 1000000],'Step',1,'Value',71, ...
    'Tag','FilterStudySeed','ValueChangedFcn',@runStudy);
place(seed,2,3);

views = uigridlayout(root,[4 2],'Tag','FilterStudyPanels', ...
    'RowSpacing',8,'ColumnSpacing',9,'Padding',[0 0 0 0], ...
    'BackgroundColor',aqua);
views.Layout.Row = 3;
titles = {'Clean reference','Same noisy input','Gaussian | sigma 1','Median | 3 x 3'};
cards = gobjects(1,4);
ax = gobjects(1,4);
for i = 1:4
    cards(i) = uipanel(views,'Title',titles{i},'FontWeight','bold', ...
        'BackgroundColor',[1 1 1],'ForegroundColor',ink,'Scrollable','off', ...
        'Tag',sprintf('FilterStudyCard%d',i));
    inner = uigridlayout(cards(i),[1 1],'Padding',[5 4 5 4], ...
        'BackgroundColor',[1 1 1]);
    ax(i) = uiaxes(inner,'Tag',sprintf('FilterStudyAxes%d',i));
end
metrics = uitable(root,'Tag','FilterStudyMetrics', ...
    'ColumnName',{'Output','PSNR (dB)','SSIM','PSNR gain (dB)'}, ...
    'ColumnWidth',{'auto','auto','auto','auto'},'RowName',[], ...
    'ColumnEditable',[false false false false]);
metrics.Layout.Row = 4;
note = uilabel(root,'Tag','FilterStudyNote','WordWrap','on','FontColor',ink, ...
    'Text','Scores compare with the selected clean reference, not the noisy input.');
note.Layout.Row = 5;
reference = uint8([]);
referenceName = 'Built-in sample';
compact = [];
fig.SizeChangedFcn = @resize;
resize();
setSample();
fig.Visible = 'on';

    function setSample(varargin)
        [x,y] = meshgrid(linspace(0,1,360),linspace(0,1,260));
        % Defined analytic sample; no bundled or downloaded image data.
        intensity = 122 + 90*(1-y);
        sun = (x-.73).^2 + ((y-.24)*.70).^2 < .0050;
        intensity(sun) = 234;
        ridge = .55+.095*sin(12*x)+.065*cos(22*x+.5);
        foreground = y > ridge;
        intensity(foreground) = 73-18*y(foreground)+ ...
            11*cos(85*x(foreground)).*cos(30*y(foreground));
        water = y > .78;
        intensity(water) = 74+18*sin(90*y(water)+8*x(water));
        reference = uint8(round(intensity));
        referenceName = 'Built-in sample';
        runStudy();
    end

    function chooseReference(varargin)
        [file,path] = uigetfile({'*.png;*.jpg;*.jpeg;*.tif;*.tiff;*.bmp','Image files'}, ...
            'Choose a clean reference image');
        if isequal(file,0), return; end
        try
            filename = fullfile(path,file);
            info = imfinfo(filename);
            if numel(info) ~= 1 || double(info.Width)*double(info.Height) > 24e6
                error('SmartPixel:ReferenceSize','Pick one image up to 24 megapixels.');
            end
            [data,map] = imread(filename);
            if ~isempty(map), data = ind2rgb(data,map); end
            if ~(ismatrix(data) || (ndims(data)==3 && size(data,3)==3)) || ...
                    any([size(data,1) size(data,2)] < 16)
                error('SmartPixel:ReferenceFormat','Use a grayscale or RGB image, at least 16 by 16.');
            end
            sample = im2uint8(data);
            extent = [size(sample,1) size(sample,2)];
            reduced = max(extent)>720;
            if reduced
                target = round(extent.*(720/max(extent)));
                if any(target < 16)
                    error('SmartPixel:ReferenceAspect','Crop the reference to a less extreme aspect ratio.');
                end
                sample = imresize(sample,target,'bilinear');
            end
            reference = sample;
            if reduced
                referenceName = 'Loaded reference (resampled)';
            else
                referenceName = 'Loaded reference';
            end
            runStudy();
        catch issue
            uialert(fig,issue.message,'Unable to load reference','Icon','error');
        end
    end

    function changeNoise(varargin)
        if strcmp(noise.Value,'gaussian')
            strength.Value = 20;
        else
            strength.Value = 12;
        end
        runStudy();
    end

    function runStudy(varargin)
        seed.Value = round(seed.Value);
        study = pixelFilterStudy(reference,noise.Value,strength.Value,seed.Value);
        if strcmp(noise.Value,'gaussian')
            strengthLabel.Text = 'Noise sigma (0-255)';
        else
            strengthLabel.Text = 'Affected pixels (%)';
        end
        frames = {reference,study.noisy,study.gaussian,study.median};
        for k = 1:4
            frame = frames{k};
            if ismatrix(frame)
                imshow(frame,[0 255],'Parent',ax(k));
            else
                imshow(frame,'Parent',ax(k));
            end
            ax(k).Visible = 'off';
        end
        names = {'Noisy baseline';'Gaussian';'Median'};
        rows = cell(3,4);
        for k = 1:3
            p = study.metrics(k,1);
            q = study.metrics(k,2);
            if k==1 || ~isfinite(p) || ~isfinite(study.metrics(1,1))
                gain = 'n/a';
            else
                gain = sprintf('%+.2f',p-study.metrics(1,1));
            end
            rows(k,:) = {names{k},sprintf('%.2f',p),sprintf('%.4f',q),gain};
        end
        metrics.Data = rows;
        note.Text = sprintf(['%s | %d x %d pixels | seed %d. ' ...
            'PSNR and SSIM are measured against the clean reference.'], ...
            referenceName,size(reference,2),size(reference,1),seed.Value);
    end

    function resize(varargin)
        bounds = fig.Position;
        viewport.Position = [1 1 bounds(3:4)];
        narrow = bounds(3)<680;
        if ~isequal(narrow,compact)
            compact = narrow;
            if compact
                r = [1 2 3 4]; c = [1 1 1 1];
                views.RowHeight = {'1x','1x','1x','1x'};
                views.ColumnWidth = {'1x',1};
            else
                r = [1 1 2 2]; c = [1 2 1 2];
                views.RowHeight = {'1x','1x',1,1};
                views.ColumnWidth = {'1x','1x'};
            end
            for k = 1:4
                place(cards(k),r(k),c(k));
            end
        end
        if compact
            minimumPlots = 894;
        else
            minimumPlots = 410;
        end
        root.RowHeight = {67,51,max(minimumPlots,bounds(4)-315),108,25};
    end

    function place(component,row,column)
        component.Layout.Row = row;
        component.Layout.Column = column;
    end
end
