function fig=pixelOptimizationDemo()
% Opt-in experiment for either an uploaded image or a known-mask example.
fig=uifigure('Name','Segmentation optimization','Position',[100 100 850 610]);
layout=uigridlayout(fig,[4 2],'RowHeight',{35,'1x',160,32});
loadButton=uibutton(layout,'Text','Load image','Tag','OptimizationLoad','ButtonPushedFcn',@loadImage);
runButton=uibutton(layout,'Text','Compare segmentation','Tag','OptimizationRun','ButtonPushedFcn',@runComparison);
inputAxes=uiaxes(layout,'Tag','OptimizationInput');
outputAxes=uiaxes(layout,'Tag','OptimizationMask');
report=uitable(layout,'Tag','OptimizationReport');
report.Layout.Column=[1 2];
status=uilabel(layout,'Tag','OptimizationStatus');
status.Layout.Column=[1 2];
reference=false(96,128);
reference(26:45,32:48)=true;
reference(57:75,80:101)=true;
image=uint8(repmat(linspace(20,120,128),96,1)+130*reference);
imshow(image,'Parent',inputAxes);
title(inputAxes,'Synthetic input with known mask');
status.Text='Run comparison or load a grayscale/RGB image.';

    function loadImage(~,~)
        [file,folder]=uigetfile({'*.png;*.jpg;*.jpeg;*.tif;*.bmp','Images'});
        if isequal(file,0)
            return
        end
        try
            loaded=pixelLoadValidated(fullfile(folder,file));
            image=loaded;
            reference=[];
            imshow(image,'Parent',inputAxes);
            title(inputAxes,'Loaded image');
            cla(outputAxes);
            title(outputAxes,'');
            report.Data=[];
            status.Text='Run comparison. IoU requires a reference mask.';
        catch err
            status.Text=err.message;
        end
    end

    function runComparison(~,~)
        try
            [mask,components,data]=pixelOptimize(image,Reference=reference);
            imshow(mask,'Parent',outputAxes);
            title(outputAxes,'Selected foreground mask');
            report.Data=data;
            status.Text=sprintf('%d connected components',numel(components));
        catch err
            cla(outputAxes);
            report.Data=[];
            status.Text=err.message;
        end
    end
end
