function fig=pixelOptimizationDemo(selectFile)
% Opt-in segmentation with an optional same-size binary reference mask.
arguments
    selectFile (1,1) function_handle = @uigetfile
end
fig=uifigure('Name','Segmentation optimization','Tag','OptimizationFigure','Position',[100 100 850 610]);
layout=uigridlayout(fig,[4 2],'RowHeight',{40,'1x',160,40});
controls=uigridlayout(layout,[1 4],'Padding',[0 0 0 0]);
controls.Layout.Column=[1 2];
uibutton(controls,'Text','Load image','Tag','OptimizationLoad','ButtonPushedFcn',@loadImage);
uibutton(controls,'Text','Load reference mask','Tag','OptimizationReference','ButtonPushedFcn',@loadReference);
clearButton=uibutton(controls,'Text','Clear reference','Tag','OptimizationClear','ButtonPushedFcn',@clearReference);
uibutton(controls,'Text','Compare segmentation','Tag','OptimizationRun','ButtonPushedFcn',@runComparison);
inputAxes=uiaxes(layout,'Tag','OptimizationInput');
outputAxes=uiaxes(layout,'Tag','OptimizationMask');
report=uitable(layout,'Tag','OptimizationReport');
report.Layout.Column=[1 2];
status=uilabel(layout,'Tag','OptimizationStatus','WordWrap','on');
status.Layout.Column=[1 2];
reference=false(96,128);
reference(26:45,32:48)=true;
reference(57:75,80:101)=true;
image=uint8(repmat(linspace(20,120,128),96,1)+130*reference);
imshow(image,'Parent',inputAxes);
title(inputAxes,'Synthetic input with known mask');
status.Text='Compare with the example mask, or load an image and its optional binary mask.';

    function clearResults()
        cla(outputAxes);
        title(outputAxes,'');
        report.Data=[];
    end

    function loadImage(~,~)
        [file,folder]=selectFile({'*.png;*.jpg;*.jpeg;*.tif;*.bmp','Images'});
        if isequal(file,0)
            return
        end
        try
            loaded=pixelLoadValidated(fullfile(folder,file));
            if numel(loaded)>3000000 || min(size(loaded,1),size(loaded,2))<9
                error('SmartPixel:OptimizationSize','Use images at least 9x9 with at most 3 million channel samples.');
            end
            image=loaded;
            imshow(image,'Parent',inputAxes);
            title(inputAxes,'Loaded image');
            clearReference();
        catch err
            status.Text=err.message;
        end
    end

    function loadReference(~,~)
        [file,folder]=selectFile({'*.png;*.tif;*.tiff;*.bmp','Binary masks'});
        if isequal(file,0)
            return
        end
        try
            filename=fullfile(folder,file);
            info=imfinfo(filename);
            if numel(info)~=1 || info.Height~=size(image,1) || info.Width~=size(image,2)
                error('SmartPixel:MaskSize','Choose a single-frame mask with the same dimensions as the image.');
            end
            [pixels,map]=imread(filename);
            if ~isempty(map) || ~ismatrix(pixels) || ~(islogical(pixels) || isinteger(pixels))
                error('SmartPixel:MaskType','Choose a single-channel binary mask.');
            end
            if ~islogical(pixels)
                white=pixels~=0;
                if ~(all(pixels(white)==1) || all(pixels(white)==intmax(class(pixels))))
                    error('SmartPixel:MaskValues','Use 0 for background and either 1 or full intensity for foreground.');
                end
            end
            reference=logical(pixels);
            clearButton.Enable='on';
            clearResults();
            status.Text='Reference loaded. Compare to select the highest foreground IoU.';
        catch err
            status.Text=err.message;
        end
    end

    function clearReference(varargin)
        reference=[];
        clearButton.Enable='off';
        clearResults();
        status.Text='Feature-based selection. Load a binary reference mask to optimize and measure IoU.';
    end

    function runComparison(~,~)
        try
            [mask,components,data]=pixelOptimize(image,Reference=reference);
            imshow(mask,'Parent',outputAxes);
            title(outputAxes,'Selected foreground mask');
            report.Data=data;
            status.Text=sprintf('%d connected components',numel(components));
        catch err
            clearResults();
            status.Text=err.message;
        end
    end
end
