classdef SmartPixelProcessorApp < matlab.apps.AppBase
    % SmartPixelProcessor MATLAB App
    %   App for loading images, applying grayscale conversion, linear
    %   brightness/contrast transform, clipping, edge detection, and
    %   real-time histogram display.

    properties (Access = public)
        UIFigure matlab.ui.Figure
        OriginalImageAxes matlab.ui.control.UIAxes
        ProcessedImageAxes matlab.ui.control.UIAxes
        HistogramAxes matlab.ui.control.UIAxes
        SpectrumAxes matlab.ui.control.UIAxes
        BrightnessSlider matlab.ui.control.Slider
        ContrastSlider matlab.ui.control.Slider
        GrayscaleSwitch matlab.ui.control.ToggleSwitch
        EdgeDetectionSwitch matlab.ui.control.ToggleSwitch
        EdgeMethodDropDown matlab.ui.control.DropDown
        FilterDropDown matlab.ui.control.DropDown
        QualityLabel matlab.ui.control.Label
        LoadButton matlab.ui.control.Button
        SaveButton matlab.ui.control.Button
        ResetButton matlab.ui.control.Button
        StatusLabel matlab.ui.control.Label
        FormulaLabel matlab.ui.control.Label
    end

    properties (Access = private)
        OriginalImage uint8
        ProcessedImage uint8
        SourcePreview uint8
        SourceHistogram
        PreviewHistogram
        OriginalImageHandle
        ProcessedImageHandle
        OriginalHistogramLine
        ProcessedHistogramLine
        SpectrumHandle
        PreviewClock = []
        Viewport
        WorkspaceGrid
        ActionBar
        ControlGroup
        ControlsGrid
        ControlItems
        PlotGrid
        PlotCards
        CompactControls = []
        PlotMode = []
        ImageFirst = []
    end

    methods (Access = private)
        function startupFcn(app)
            app.StatusLabel.Text = 'Ready. Load an image to begin.';
            app.updateImageAndDisplay();
        end

        function updateImageAndDisplay(app)
            brightness = app.BrightnessSlider.Value;
            contrast = app.ContrastSlider.Value;
            app.updateFormula(brightness,contrast);
            app.PreviewClock = [];
            if isempty(app.OriginalImage)
                return;
            end
            % Keep the full-resolution applied output separate from display previews.
            app.ProcessedImage = app.processFrame(app.OriginalImage,brightness,contrast);
            app.renderFrame(app.ProcessedImage, app.SourceHistogram, app.analysisSample(app.ProcessedImage));
            if isequal(size(app.OriginalImage),size(app.ProcessedImage))
                [p,s] = pixelQuality(app.OriginalImage,app.ProcessedImage);
                app.QualityLabel.Text = sprintf('PSNR: %.2f dB | SSIM: %.4f',p,s);
            else
                app.QualityLabel.Text = 'PSNR / SSIM: not comparable (different dimensions)';
            end
            app.StatusLabel.Text = 'Applied at full resolution.';
        end

        function previewSliderChange(app,brightness,contrast)
            app.updateFormula(brightness,contrast);
            if isempty(app.SourcePreview)
                return;
            end
            if ~isempty(app.PreviewClock) && toc(app.PreviewClock) < .04
                return;
            end
            app.PreviewClock = tic;
            preview = app.processFrame(app.SourcePreview,brightness,contrast);
            app.renderFrame(preview,app.PreviewHistogram,preview);
            app.QualityLabel.Text = 'PSNR / SSIM update on release.';
            app.StatusLabel.Text = 'Live preview: release to apply full resolution.';
            drawnow limitrate nocallbacks;
        end

        function image = analysisSample(~,image)
            extent = size(image);
            if max(extent(1:2)) > 480
                target = max(1,round(extent(1:2) .* (480/max(extent(1:2)))));
                image = imresize(image,target,'bilinear');
            end
        end

        function values = intensityShare(~,image)
            counts = histcounts(image(:),-0.5:255.5);
            values = 100 .* counts ./ numel(image);
        end

        function renderFrame(app,frame,referenceHistogram,spectrumInput)
            if isempty(app.OriginalImageHandle) || ~isgraphics(app.OriginalImageHandle)
                app.OriginalImageHandle = imshow(app.OriginalImage,'Parent',app.OriginalImageAxes);
                app.OriginalImageAxes.Visible = 'off';
            end
            if isempty(app.ProcessedImageHandle) || ~isgraphics(app.ProcessedImageHandle)
                app.ProcessedImageHandle = imshow(frame,'Parent',app.ProcessedImageAxes);
                app.ProcessedImageHandle.CDataMapping = 'scaled';
                colormap(app.ProcessedImageAxes,gray(256));
                app.ProcessedImageAxes.CLim = [0 255];
                app.ProcessedImageAxes.Visible = 'off';
            else
                % Updating existing chart objects avoids flashing or resetting zoom.
                app.ProcessedImageHandle.CData = frame;
            end

            afterHistogram = app.intensityShare(frame);
            if isempty(app.OriginalHistogramLine) || isempty(app.ProcessedHistogramLine) || ...
                    ~isgraphics(app.OriginalHistogramLine) || ~isgraphics(app.ProcessedHistogramLine)
                ax = app.HistogramAxes;
                cla(ax);
                hold(ax,'on');
                app.OriginalHistogramLine = stairs(ax,0:255,referenceHistogram,'--', ...
                    'Color',[0.26 0.34 0.38],'LineWidth',1.1, ...
                    'DisplayName','Original','Tag','SmartPixelOriginalHistogram');
                app.ProcessedHistogramLine = stairs(ax,0:255,afterHistogram,'-', ...
                    'Color',[0.07 0.35 0.67],'LineWidth',1.25, ...
                    'DisplayName','Processed','Tag','SmartPixelProcessedHistogram');
                hold(ax,'off');
                title(ax,'Intensity Distribution');
                xlabel(ax,'Intensity');
                ylabel(ax,'Share of samples (%)');
                xlim(ax,[0 255]);
                legend(ax,'Location','northeast','AutoUpdate','off');
                grid(ax,'on');
            else
                app.OriginalHistogramLine.YData = referenceHistogram;
                app.ProcessedHistogramLine.YData = afterHistogram;
            end

            spectrum = pixelSpectrum(spectrumInput);
            ax = app.SpectrumAxes;
            [nRows,nCols] = size(spectrum);
            if isempty(app.SpectrumHandle) || ~isgraphics(app.SpectrumHandle)
                app.SpectrumHandle = imagesc(ax,spectrum,'Tag','SmartPixelSpectrum');
                axis(ax,'image');
                title(ax,'Centered log-magnitude FFT');
                xlabel(ax,'Horizontal frequency bin');
                ylabel(ax,'Vertical frequency bin');
                colormap(ax,parula(256));
            else
                app.SpectrumHandle.CData = spectrum;
                app.SpectrumHandle.XData = [1 nCols];
                app.SpectrumHandle.YData = [1 nRows];
            end
            ax.XLimMode = 'auto';
            ax.YLimMode = 'auto';
            % A fixed scale for one sampling size makes changes comparable.
            ax.CLim = [0 log1p(255*nRows*nCols)];
        end

        function gray = convertToGrayscale(app, image)
            if size(image, 3) == 1
                gray = image;
                return;
            end

            rgb = im2double(image);
            weights = [0.299, 0.587, 0.114];
            gray = rgb(:, :, 1) * weights(1) + ...
                   rgb(:, :, 2) * weights(2) + ...
                   rgb(:, :, 3) * weights(3);
            gray = im2uint8(gray);
        end

        function output = applyLinearTransform(~,image,brightness,contrast)
            gain = 1 + contrast / 50;
            output = gain .* double(image) + brightness;
        end

        function clipped = clipImage(app, image)
            clipped = min(max(image, 0), 255);
            if ~isa(clipped, 'uint8')
                clipped = uint8(round(clipped));
            end
        end

        function edgeImage = detectEdges(app, image)
            if size(image, 3) == 3
                image = rgb2gray(image);
            end
            image = im2double(image);
            method = app.EdgeMethodDropDown.Value;
            if strcmp(method, 'Canny')
                edges = edge(image, 'Canny');
            else
                edges = edge(image, 'Sobel');
            end
            edgeImage = uint8(edges) .* uint8(255);
        end

        function updateFormula(app,brightness,contrast)
            app.FormulaLabel.Text = sprintf('Output = %.3f * input %+.1f', ...
                1 + contrast/50,brightness);
        end

        function output = processFrame(app,image,brightness,contrast)
            if strcmp(app.GrayscaleSwitch.Value,'On')
                image = app.convertToGrayscale(image);
            end
            output = app.applyLinearTransform(image,brightness,contrast);
            output = app.clipImage(output);
            output = pixelFilter(output,app.FilterDropDown.Value);
            if strcmp(app.EdgeDetectionSwitch.Value,'On')
                output = app.detectEdges(output);
            end
        end

        function setStatus(app, message)
            app.StatusLabel.Text = message;
        end

        function createComponents(app)
            % Bring back the original app's pale aqua canvas and warm reset accent.
            aqua = [0.88 0.95 0.96];
            ink = [0.10 0.17 0.20];
            app.UIFigure = uifigure('Name','SmartPixelProcessor', ...
                'Position',[100 100 1250 720],'Visible','off', ...
                'AutoResizeChildren','off','Color',aqua);
            app.Viewport = uipanel(app.UIFigure,'BorderType','none', ...
                'BackgroundColor',aqua);

            app.WorkspaceGrid = uigridlayout(app.Viewport,[4 1], ...
                'Tag','SmartPixelWorkspace','Scrollable','on', ...
                'Padding',[14 12 14 12],'RowSpacing',10, ...
                'ColumnWidth',{'1x'},'BackgroundColor',aqua);
            app.WorkspaceGrid.RowHeight = {38,162,320,78};

            app.ActionBar = uigridlayout(app.WorkspaceGrid,[1 5], ...
                'Tag','SmartPixelActions','Padding',[0 0 0 0], ...
                'ColumnSpacing',8,'BackgroundColor',aqua);
            app.ActionBar.Layout.Row = 1;
            app.LoadButton = uibutton(app.ActionBar,'push','Text','Load Image', ...
                'BackgroundColor',[0.98 0.98 0.97],'FontColor',ink, ...
                'FontSize',13,'FontWeight','bold', ...
                'ButtonPushedFcn',@(~,~) app.onLoadButtonPushed());
            app.SaveButton = uibutton(app.ActionBar,'push','Text','Save Image', ...
                'BackgroundColor',[0.98 0.98 0.97],'FontColor',ink,'FontSize',13, ...
                'ButtonPushedFcn',@(~,~) app.onSaveButtonPushed());
            app.ResetButton = uibutton(app.ActionBar,'push','Text','Reset to Default', ...
                'BackgroundColor',[0.96 0.68 0.13],'FontColor',ink, ...
                'FontSize',13,'FontWeight','bold', ...
                'ButtonPushedFcn',@(~,~) app.onResetButtonPushed());

            app.ControlGroup = uipanel(app.WorkspaceGrid,'Title','Image Adjustments', ...
                'Tag','SmartPixelAdjustments','FontSize',13,'FontWeight','bold', ...
                'BackgroundColor',aqua,'ForegroundColor',ink);
            app.ControlGroup.Layout.Row = 2;
            app.ControlsGrid = uigridlayout(app.ControlGroup,[8 4], ...
                'Padding',[12 7 14 8],'RowSpacing',3,'ColumnSpacing',10, ...
                'BackgroundColor',aqua);
            app.ControlsGrid.ColumnWidth = {112,'1x',112,'1x'};
            app.ControlsGrid.RowHeight = {38,29,27,27,1,1,1,1};
            g = app.ControlsGrid;
            onChange = @(~,~) app.onParameterChanged();
            labels = {'Brightness','Contrast','Grayscale','Edge detection', ...
                'Spatial filter','Edge method'};
            % Position the components as they are created to avoid the grid
            % auto-adding cells before the responsive layout is initialized.
            initialPairs = [1 1; 1 3; 2 1; 2 3; 3 1; 3 3];
            createLabel = @(i) uilabel(g,'Text',labels{i},'FontWeight','bold');
            widgets = cell(6,2);
            for i = 1:6
                label = createLabel(i);
                app.place(label,initialPairs(i,1),initialPairs(i,2));
                widgets{i,1} = label;
                switch i
                    case 1
                        app.BrightnessSlider = uislider(g,'Limits',[-100 100], ...
                            'Value',0,'MajorTicks',[-100 0 100], ...
                            'Tooltip','Brightness offset','ValueChangedFcn',onChange, ...
                            'ValueChangingFcn',@(~,event) app.previewSliderChange( ...
                            event.Value,app.ContrastSlider.Value));
                        widget = app.BrightnessSlider;
                    case 2
                        app.ContrastSlider = uislider(g,'Limits',[-50 50], ...
                            'Value',0,'MajorTicks',[-50 0 50], ...
                            'Tooltip','Contrast gain adjustment','ValueChangedFcn',onChange, ...
                            'ValueChangingFcn',@(~,event) app.previewSliderChange( ...
                            app.BrightnessSlider.Value,event.Value));
                        widget = app.ContrastSlider;
                    case 3
                        app.GrayscaleSwitch = uiswitch(g,'toggle','Orientation','horizontal', ...
                            'Value','Off','Tooltip','Convert the image to grayscale', ...
                            'ValueChangedFcn',onChange);
                        widget = app.GrayscaleSwitch;
                    case 4
                        app.EdgeDetectionSwitch = uiswitch(g,'toggle','Orientation','horizontal', ...
                            'Value','Off','Tooltip','Show detected edges','ValueChangedFcn',onChange);
                        widget = app.EdgeDetectionSwitch;
                    case 5
                        app.FilterDropDown = uidropdown(g, ...
                            'Items',{'None','Gaussian','Median','Sharpen'}, ...
                            'Value','None','ValueChangedFcn',onChange);
                        widget = app.FilterDropDown;
                    case 6
                        app.EdgeMethodDropDown = uidropdown(g,'Items',{'Canny','Sobel'}, ...
                            'Value','Canny','ValueChangedFcn',onChange);
                        widget = app.EdgeMethodDropDown;
                end
                app.place(widget,initialPairs(i,1),initialPairs(i,2)+1);
                widgets{i,2} = widget;
            end
            app.ControlItems = widgets;
            app.QualityLabel = uilabel(g,'Text','PSNR / SSIM: load an image', ...
                'WordWrap','on','FontColor',[0.18 0.28 0.42]);
            app.place(app.QualityLabel,4,[3 4]);

            app.PlotGrid = uigridlayout(app.WorkspaceGrid,[4 6], ...
                'Tag','SmartPixelPlots','Padding',[0 0 0 0], ...
                'ColumnSpacing',8,'RowSpacing',8,'ColumnWidth',repmat({'1x'},1,6), ...
                'BackgroundColor',aqua);
            app.PlotGrid.Layout.Row = 3;
            app.PlotGrid.RowHeight = {'1x','1x',1,1};
            [original,app.OriginalImageAxes] = app.createPlot('Original Reference',1,[4 6]);
            [processed,app.ProcessedImageAxes] = app.createPlot('Processed Image',1,[1 3]);
            [histogramCard,app.HistogramAxes] = app.createPlot('Intensity Histogram',2,[1 3]);
            [spectrumCard,app.SpectrumAxes] = app.createPlot('Frequency Spectrum (FFT)',2,[4 6]);
            app.PlotCards = [original processed histogramCard spectrumCard];

            footer = uigridlayout(app.WorkspaceGrid,[2 1], ...
                'RowHeight',{'1x','1x'},'RowSpacing',4,'Padding',[0 0 0 0], ...
                'BackgroundColor',aqua);
            footer.Layout.Row = 4;
            app.StatusLabel = uilabel(footer,'Text','','FontWeight','bold','WordWrap','on');
            app.FormulaLabel = uilabel(footer,'Text','','FontAngle','italic','WordWrap','on');

            app.resizeWorkspace();
            app.UIFigure.SizeChangedFcn = @(~,~) app.resizeWorkspace();
        end

        function [card,axes] = createPlot(app,caption,row,columns)
            % Keep the UI axes inside a non-scrollable panel; only the
            % workspace scrolls when a compact window cannot fit the plots.
            card = uipanel(app.PlotGrid,'Title',caption,'FontWeight','bold', ...
                'FontSize',13,'ForegroundColor',[0.10 0.17 0.20], ...
                'Scrollable','off','BackgroundColor',[1 1 1]);
            app.place(card,row,columns);
            inner = uigridlayout(card,[1 1],'Padding',[8 6 8 6], ...
                'BackgroundColor',[1 1 1]);
            axes = uiaxes(inner);
        end

        function resizeWorkspace(app)
            bounds = app.UIFigure.Position;
            width = bounds(3);
            height = bounds(4);
            app.Viewport.Position = [1 1 width height];
            imageFirst = width >= 1000;
            if ~isequal(app.ImageFirst,imageFirst)
                app.ImageFirst = imageFirst;
                if imageFirst
                    % Desktop follows the original, image-first workflow.
                    app.PlotGrid.Layout.Row = 1;
                    app.ActionBar.Layout.Row = 2;
                    app.ControlGroup.Layout.Row = 3;
                    app.ActionBar.ColumnWidth = {'1x',126,126,146,'1x'};
                    actionColumns = [2 3 4];
                else
                    % Keep common actions visible before the scrolling previews.
                    app.ActionBar.Layout.Row = 1;
                    app.ControlGroup.Layout.Row = 2;
                    app.PlotGrid.Layout.Row = 3;
                    app.ActionBar.ColumnWidth = {'1x','1x','1x',1,1};
                    actionColumns = [1 2 3];
                end
                app.place(app.LoadButton,1,actionColumns(1));
                app.place(app.SaveButton,1,actionColumns(2));
                app.place(app.ResetButton,1,actionColumns(3));
            end
            if width < 460
                app.ResetButton.Text = 'Reset';
            else
                app.ResetButton.Text = 'Reset to Default';
            end
            compactControls = width < 680;
            if ~isequal(app.CompactControls,compactControls)
                app.CompactControls = compactControls;
                g = app.ControlsGrid;
                if compactControls
                    g.ColumnWidth = {118,'1x',1,1};
                    g.RowHeight = {38,38,29,29,27,27,27,1};
                    slots = [(1:6)' ones(6,1)];
                    app.place(app.QualityLabel,7,[1 2]);
                else
                    g.ColumnWidth = {112,'1x',112,'1x'};
                    g.RowHeight = {38,29,27,27,1,1,1,1};
                    slots = [1 1; 1 3; 2 1; 2 3; 3 1; 3 3];
                    app.place(app.QualityLabel,4,[3 4]);
                end
                for i = 1:6
                    app.place(app.ControlItems{i,1},slots(i,1),slots(i,2));
                    app.place(app.ControlItems{i,2},slots(i,1),slots(i,2)+1);
                end
            end
            if compactControls
                controlsHeight = 286;
            else
                controlsHeight = 182;
            end

            if width >= 620
                plotMode = 2;
                rows = [1 1 2 2];
                columns = [4 6; 1 3; 1 3; 4 6];
                plotRows = {'1x','1x',1,1};
                minPlots = 412;
            else
                plotMode = 1;
                rows = [1 2 3 4];
                columns = repmat([1 6],4,1);
                plotRows = {'1x','1x','1x','1x'};
                minPlots = 980;
            end
            if ~isequal(app.PlotMode,plotMode)
                app.PlotMode = plotMode;
                app.PlotGrid.RowHeight = plotRows;
                for i = 1:4
                    app.place(app.PlotCards(i),rows(i),columns(i,:));
                end
            end
            % Fixed minimums let the workspace scroll rather than squash plots.
            % The same axes and controls survive all resizes.
            otherHeight = 38 + controlsHeight + 48 + 24 + 30;
            plotHeight = max(minPlots,height-otherHeight);
            if imageFirst
                app.WorkspaceGrid.RowHeight = {plotHeight,38,controlsHeight,48};
            else
                app.WorkspaceGrid.RowHeight = {38,controlsHeight,plotHeight,48};
            end
        end

        function place(~,component,row,columns)
            component.Layout.Row = row;
            component.Layout.Column = columns;
        end

        function onParameterChanged(app)
            app.updateImageAndDisplay();
        end

        function onLoadButtonPushed(app)
            [file, path] = uigetfile({'*.png;*.jpg;*.jpeg;*.tif;*.tiff;*.bmp', 'Images (*.png,*.jpg,*.jpeg,*.tif,*.tiff,*.bmp)'}, 'Load Image');
            if isequal(file, 0)
                return;
            end
            try
                app.loadImageFile(fullfile(path,file));
            catch
                app.StatusLabel.Text = 'Unable to load image.';
            end
        end

        function onSaveButtonPushed(app)
            if isempty(app.ProcessedImage)
                app.StatusLabel.Text = 'No processed image available to save.';
                return;
            end
            [file, path] = uiputfile({'*.png', 'PNG Image (*.png)'; '*.jpg;*.jpeg', 'JPEG Image (*.jpg, *.jpeg)'; '*.tif;*.tiff', 'TIFF Image (*.tif, *.tiff)'}, 'Save Processed Image');
            if isequal(file, 0)
                return;
            end
            try
                app.saveImageFile(fullfile(path,file));
            catch
                app.StatusLabel.Text = 'Unable to save image.';
            end
        end

        function onResetButtonPushed(app)
            app.BrightnessSlider.Value = 0;
            app.ContrastSlider.Value = 0;
            app.GrayscaleSwitch.Value = 'Off';
            app.EdgeDetectionSwitch.Value = 'Off';
            app.EdgeMethodDropDown.Value = 'Canny';
            app.FilterDropDown.Value = 'None';
            app.updateImageAndDisplay();
            app.StatusLabel.Text = 'Reset controls to default values.';
        end
    end

    methods (Access = public)
        function app = SmartPixelProcessorApp()
            app.createComponents();
            registerApp(app, app.UIFigure);
            runStartupFcn(app, @startupFcn);
            app.UIFigure.Visible = 'on';
        end

        function delete(app)
            if ~isempty(app.UIFigure) && isvalid(app.UIFigure)
                delete(app.UIFigure);
            end
        end

        function loadImageFile(app, filename)
            [img,map] = imread(filename);
            if ~isempty(map), img = ind2rgb(img,map); end
            if ~(ismatrix(img) || (ndims(img)==3 && size(img,3)==3))
                error('SmartPixel:InvalidImage','Expected grayscale or RGB image.');
            end
            app.OriginalImage = im2uint8(img);
            app.SourcePreview = app.analysisSample(app.OriginalImage);
            app.SourceHistogram = app.intensityShare(app.OriginalImage);
            app.PreviewHistogram = app.intensityShare(app.SourcePreview);
            cla(app.OriginalImageAxes);
            cla(app.ProcessedImageAxes);
            cla(app.SpectrumAxes);
            app.updateImageAndDisplay();
        end

        function saveImageFile(app, filename)
            if isempty(app.ProcessedImage)
                error('SmartPixel:NoImage','Load an image first.');
            end
            imwrite(app.ProcessedImage,filename);
            app.StatusLabel.Text = 'Processed image saved.';
        end

        function resetControls(app)
            app.onResetButtonPushed();
        end

        function outputImage = processImage(app, inputImage)
            if nargin < 2 || isempty(inputImage)
                inputImage = app.OriginalImage;
            end
            if isempty(inputImage)
                outputImage = uint8([]);
                return;
            end
            outputImage = app.processFrame(inputImage, ...
                app.BrightnessSlider.Value,app.ContrastSlider.Value);
        end
    end
end
