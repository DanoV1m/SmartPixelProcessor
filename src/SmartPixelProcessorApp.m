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
        BrightnessSlider matlab.ui.control.Slider
        ContrastSlider matlab.ui.control.Slider
        GrayscaleSwitch matlab.ui.control.ToggleSwitch
        EdgeDetectionSwitch matlab.ui.control.ToggleSwitch
        EdgeMethodDropDown matlab.ui.control.DropDown
        FilterDropDown matlab.ui.control.DropDown
        AnalysisDropDown matlab.ui.control.DropDown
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
            app.setFormula();
            if isempty(app.OriginalImage)
                cla(app.OriginalImageAxes);
                cla(app.ProcessedImageAxes);
                cla(app.HistogramAxes);
                return;
            end

            app.ProcessedImage = app.processImage(app.OriginalImage);

            imshow(app.OriginalImage, 'Parent', app.OriginalImageAxes);
            app.OriginalImageAxes.Visible = 'off';
            imshow(app.ProcessedImage, 'Parent', app.ProcessedImageAxes);
            app.ProcessedImageAxes.Visible = 'off';
            if strcmp(app.AnalysisDropDown.Value,'FFT')
                spectrum = pixelSpectrum(app.ProcessedImage);
                imagesc(app.HistogramAxes,spectrum);
                axis(app.HistogramAxes,'image');
                app.HistogramAxes.XLimMode = 'auto';
                app.HistogramAxes.YLimMode = 'auto';
                title(app.HistogramAxes,'Centered log-magnitude FFT');
                xlabel(app.HistogramAxes,'Frequency bin');
                ylabel(app.HistogramAxes,'Frequency bin');
            else
                axis(app.HistogramAxes,'normal');
                app.HistogramAxes.YLimMode = 'auto';
                app.updateHistogram(app.ProcessedImage);
            end
            if isequal(size(app.OriginalImage),size(app.ProcessedImage))
                [p,s] = pixelQuality(app.OriginalImage,app.ProcessedImage);
                app.QualityLabel.Text = sprintf('PSNR: %.2f dB | SSIM: %.4f',p,s);
            else
                app.QualityLabel.Text = 'PSNR / SSIM: not comparable (different dimensions)';
            end
            app.StatusLabel.Text = 'Processed image updated.';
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

        function imageOut = applyLinearTransform(app, image)
            c = 1 + app.ContrastSlider.Value / 50;
            b = app.BrightnessSlider.Value;
            imageOut = c .* double(image) + b;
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

        function updateHistogram(app, image)
            if isempty(image)
                return;
            end
            histogram(app.HistogramAxes, image(:), -0.5:255.5, ...
                'FaceColor', [0.2, 0.6, 0.9], 'EdgeColor', 'none');
            app.HistogramAxes.XLim = [0, 255];
            app.HistogramAxes.Title.String = 'Intensity Distribution';
            app.HistogramAxes.XLabel.String = 'Intensity';
            app.HistogramAxes.YLabel.String = 'Pixel Count';
        end

        function setFormula(app)
            c = 1 + app.ContrastSlider.Value / 50;
            b = app.BrightnessSlider.Value;
            app.FormulaLabel.Text = sprintf('Output = %.3f * input %+.1f',c,b);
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
                'Spatial filter','Edge method','Analysis'};
            % Position the components as they are created to avoid the grid
            % auto-adding cells before the responsive layout is initialized.
            initialPairs = [1 1; 1 3; 2 1; 2 3; 3 1; 3 3; 4 1];
            createLabel = @(i) uilabel(g,'Text',labels{i},'FontWeight','bold');
            widgets = cell(7,2);
            for i = 1:7
                label = createLabel(i);
                app.place(label,initialPairs(i,1),initialPairs(i,2));
                widgets{i,1} = label;
                switch i
                    case 1
                        app.BrightnessSlider = uislider(g,'Limits',[-100 100], ...
                            'Value',0,'MajorTicks',[-100 0 100], ...
                            'Tooltip','Brightness offset', 'ValueChangedFcn',onChange);
                        widget = app.BrightnessSlider;
                    case 2
                        app.ContrastSlider = uislider(g,'Limits',[-50 50], ...
                            'Value',0,'MajorTicks',[-50 0 50], ...
                            'Tooltip','Contrast gain adjustment','ValueChangedFcn',onChange);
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
                    case 7
                        app.AnalysisDropDown = uidropdown(g,'Items',{'Histogram','FFT'}, ...
                            'Value','Histogram','ValueChangedFcn',onChange);
                        widget = app.AnalysisDropDown;
                end
                app.place(widget,initialPairs(i,1),initialPairs(i,2)+1);
                widgets{i,2} = widget;
            end
            app.ControlItems = widgets;
            app.QualityLabel = uilabel(g,'Text','PSNR / SSIM: load an image', ...
                'WordWrap','on','FontColor',[0.18 0.28 0.42]);
            app.place(app.QualityLabel,4,[3 4]);

            app.PlotGrid = uigridlayout(app.WorkspaceGrid,[3 6], ...
                'Tag','SmartPixelPlots','Padding',[0 0 0 0], ...
                'ColumnSpacing',8,'RowSpacing',8,'ColumnWidth',repmat({'1x'},1,6), ...
                'BackgroundColor',aqua);
            app.PlotGrid.Layout.Row = 3;
            app.PlotGrid.RowHeight = {'1x',1,1};
            [original,app.OriginalImageAxes] = app.createPlot('Original Reference',1,[5 6]);
            [processed,app.ProcessedImageAxes] = app.createPlot('Processed Image',1,[3 4]);
            [analysis,app.HistogramAxes] = app.createPlot('Histogram / FFT',1,[1 2]);
            app.PlotCards = [original processed analysis];
            title(app.HistogramAxes,'Histogram');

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
                    g.RowHeight = {38,38,29,29,27,27,27,35};
                    slots = [(1:7)' ones(7,1)];
                    app.place(app.QualityLabel,8,[1 2]);
                else
                    g.ColumnWidth = {112,'1x',112,'1x'};
                    g.RowHeight = {38,29,27,27,1,1,1,1};
                    slots = [1 1; 1 3; 2 1; 2 3; 3 1; 3 3; 4 1];
                    app.place(app.QualityLabel,4,[3 4]);
                end
                for i = 1:7
                    app.place(app.ControlItems{i,1},slots(i,1),slots(i,2));
                    app.place(app.ControlItems{i,2},slots(i,1),slots(i,2)+1);
                end
            end
            if compactControls
                controlsHeight = 322;
            else
                controlsHeight = 182;
            end

            if width >= 1000
                plotMode = 3;
                rows = [1 1 1]; columns = [5 6; 3 4; 1 2];
                plotRows = {'1x',1,1};
                minPlots = 316;
            elseif width >= 620
                plotMode = 2;
                rows = [1 1 2]; columns = [4 6; 1 3; 1 6];
                plotRows = {'1x','1x',1};
                minPlots = 526;
            else
                plotMode = 1;
                rows = [1 2 3]; columns = repmat([1 6],3,1);
                plotRows = {'1x','1x','1x'};
                minPlots = 756;
            end
            if ~isequal(app.PlotMode,plotMode)
                app.PlotMode = plotMode;
                app.PlotGrid.RowHeight = plotRows;
                for i = 1:3
                    app.place(app.PlotCards(i),rows(i),columns(i,:));
                end
            end
            % Fixed minimums let the workspace scroll rather than squash plots.
            % The same axes and controls survive all resizes.
            otherHeight = 38 + controlsHeight + 78 + 24 + 30;
            plotHeight = max(minPlots,height-otherHeight);
            if imageFirst
                app.WorkspaceGrid.RowHeight = {plotHeight,38,controlsHeight,78};
            else
                app.WorkspaceGrid.RowHeight = {38,controlsHeight,plotHeight,78};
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
            app.AnalysisDropDown.Value = 'Histogram';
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
            image = inputImage;
            if strcmp(app.GrayscaleSwitch.Value, 'On')
                image = app.convertToGrayscale(image);
            end
            image = app.applyLinearTransform(image);
            image = app.clipImage(image);
            image = pixelFilter(image, app.FilterDropDown.Value);
            if strcmp(app.EdgeDetectionSwitch.Value, 'On')
                image = app.detectEdges(image);
            end
            outputImage = image;
        end
    end
end
