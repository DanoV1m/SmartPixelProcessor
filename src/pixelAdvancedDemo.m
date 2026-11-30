function fig=pixelAdvancedDemo()
% Independent synthetic-fixture laboratory; never changes the loaded image.
[x,y]=meshgrid(0:95,0:95);
ref=uint8(round(55+60*x/95+85*(x>30 & x<68 & y>20 & y<72)));
psf=ones(5)/25;
fig=uifigure('Name','Advanced image research','Tag','AdvancedResearchFigure','Position',[100 100 1100 700]);
layout=uigridlayout(fig,[4 3]);
layout.RowHeight={78,'1x',160,65};
layout.ColumnWidth={'1x','1x','1x'};
controls=uigridlayout(layout,[2 4]);controls.Layout.Row=1;controls.Layout.Column=[1 3];
controls.RowHeight={22,30};
labels={'Experiment','Noise sigma','Regularization lambda','Run experiment'};
for k=1:4
 q=uilabel(controls,'Text',labels{k});q.Layout.Row=1;q.Layout.Column=k;
end
mode=uidropdown(controls,'Items',{'Adaptive denoising','Otsu segmentation','Known-PSF restoration'},'Tag','AdvancedMode');
mode.Layout.Row=2;mode.Layout.Column=1;
sigma=uieditfield(controls,'numeric','Limits',[0 60],'Value',12,'Tag','AdvancedSigma');
sigma.Layout.Row=2;sigma.Layout.Column=2;
lambda=uieditfield(controls,'numeric','Limits',[.0001 1],'Value',.01,'Tag','AdvancedLambda');
lambda.Layout.Row=2;lambda.Layout.Column=3;
run=uibutton(controls,'Text','Run','Tag','AdvancedRun');run.Layout.Row=2;run.Layout.Column=4;
ax1=uiaxes(layout);ax1.Layout.Row=2;ax1.Layout.Column=1;
ax2=uiaxes(layout);ax2.Layout.Row=2;ax2.Layout.Column=2;
ax3=uiaxes(layout);ax3.Layout.Row=2;ax3.Layout.Column=3;ax3.Tag='AdvancedOutput';
report=uitable(layout,'Tag','AdvancedReport');report.Layout.Row=3;report.Layout.Column=[1 3];
note=uilabel(layout,'Text','Synthetic reference, seed 17. Select an experiment.','Tag','AdvancedStatus','WordWrap','on');
note.Layout.Row=4;note.Layout.Column=[1 3];
run.ButtonPushedFcn=@(~,~)experiment();
    function experiment()
        run.Enable='off';
        guard=onCleanup(@()enableRun());
        try
            switch mode.Value
                case 'Adaptive denoising'
                    stream=RandStream('mt19937ar','Seed',17);
                    degraded=uint8(round(min(max(double(ref)+sigma.Value*randn(stream,size(ref)),0),255)));
                    result=pixelAdvanced(degraded,"Adaptive Wiener",NoiseVariance=sigma.Value^2);
                    report.Data=pixelCompareAdvanced(ref,degraded,"Noise",NoiseVariance=sigma.Value^2);
                    note.Text='Gaussian noise; local Wiener versus median. Same noisy input, warmed three-repeat timings.';
                case 'Otsu segmentation'
                    degraded=ref;
                    result=pixelAdvanced(degraded,"Otsu mask");
                    report.Data=table(nnz(result)/numel(result),'VariableNames',{'ForegroundFraction'});
                    note.Text='Global Otsu threshold. Foreground fraction is not segmentation accuracy.';
                otherwise
                    degraded=uint8(round(min(max(imfilter(double(ref),psf,'circular','conv'),0),255)));
                    result=pixelAdvanced(degraded,"Regularized restoration",PSF=psf,Lambda=lambda.Value);
                    report.Data=pixelCompareAdvanced(ref,degraded,"Blur",PSF=psf,Lambda=lambda.Value);
                    note.Text='Known 5x5 box PSF, periodic boundaries, quantized input. No blind restoration guarantee.';
            end
            imshow(ref,'Parent',ax1);title(ax1,'Reference');
            imshow(degraded,'Parent',ax2);title(ax2,'Input');
            imshow(result,'Parent',ax3);title(ax3,'Result');
        catch e
            report.Data=table();cla(ax1);cla(ax2);cla(ax3);
            note.Text=['Experiment failed: ' e.message];
        end
    end
    function enableRun()
        if isvalid(run),run.Enable='on';end
    end
end
