function fig=pixelNoiseDemo()
% Interactive synthetic experiment, isolated from the main app and RNG.
[x,y]=meshgrid(0:127,0:127);
reference=uint8(50+round(90*x/127)+70*(x>48 & x<96 & y>32 & y<96));
fig=uifigure('Name','Controlled noise research','Position',[120 120 1050 720]);
grid=uigridlayout(fig,[4 3]);
grid.RowHeight={92,'1x','1x',156};grid.ColumnWidth={'1x','1x','1x'};
controls=uigridlayout(grid,[2 5]);
controls.Layout.Row=1;controls.Layout.Column=[1 3];
controls.RowHeight={24,30};controls.ColumnWidth={'1x','1x','1x','1x',100};
labels={'Noise model','Strength (see status)','Random seed','FFT cutoff (cyc/px)','Experiment'};
for k=1:5
    label=uilabel(controls,'Text',labels{k});label.Layout.Row=1;label.Layout.Column=k;
end
kind=uidropdown(controls,'Items',{'impulse','gaussian'},'Value','impulse','Tag','NoiseKind');
kind.Layout.Row=2;kind.Layout.Column=1;
strength=uieditfield(controls,'numeric','Limits',[0 1],'Value',0.08,'Tag','NoiseStrength');
strength.Layout.Row=2;strength.Layout.Column=2;
seed=uieditfield(controls,'numeric','Limits',[0 4294967295],'RoundFractionalValues','on','Value',17,'Tag','NoiseSeed');
seed.Layout.Row=2;seed.Layout.Column=3;
cutoff=uieditfield(controls,'numeric','Limits',[0.005 0.5],'Value',0.08,'Tag','NoiseCutoff');
cutoff.Layout.Row=2;cutoff.Layout.Column=4;
runButton=uibutton(controls,'push','Text','Run','Tag','NoiseRun');
runButton.Layout.Row=2;runButton.Layout.Column=5;
axesList=gobjects(1,5);
for k=1:5
    ax=uiaxes(grid);ax.Layout.Row=1+ceil(k/3);ax.Layout.Column=mod(k-1,3)+1;axesList(k)=ax;
end
note=uilabel(grid,'Text','','WordWrap','on','Tag','NoiseStatus');
note.Layout.Row=3;note.Layout.Column=3;
t=uitable(grid,'Tag','NoiseReport');t.Layout.Row=4;t.Layout.Column=[1 3];
kind.ValueChangedFcn=@(~,~)changeKind();
runButton.ButtonPushedFcn=@(~,~)runExperiment();
runExperiment();
    function changeKind()
        if strcmp(kind.Value,'gaussian')
            strength.Limits=[0 100];strength.Value=15;
            note.Text='Gaussian strength is sigma in intensity units before clipping. Press Run to apply.';
        else
            strength.Value=0.08;strength.Limits=[0 1];
            note.Text='Impulse strength is probability per channel sample. Press Run to apply.';
        end
    end
    function runExperiment()
        try
            [report,images]=pixelNoiseLab(reference,kind.Value,strength.Value,seed.Value,cutoff.Value);
            allImages=[{reference},images];
            names={'Reference','Noisy','Gaussian sigma 1','Median 3x3',sprintf('FFT fc %.3f',cutoff.Value)};
            for i=1:5
                imshow(allImages{i},'Parent',axesList(i));title(axesList(i),names{i});
            end
            t.Data=report;
            note.Text=sprintf('%s | strength %.3g | seed %.0f. Known reference; fixed spatial filters; PSNR/SSIM are not universal perceptual rankings.',kind.Value,strength.Value,seed.Value);
        catch e
            note.Text=['Experiment failed: ' e.message];
            t.Data=table();
        end
    end
end
