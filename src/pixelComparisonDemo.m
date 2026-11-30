function fig=pixelComparisonDemo()
% Standalone bounded comparison, does not modify the loaded image.
[x,y]=meshgrid(0:95,0:95);
reference=uint8(45+round(90*x/95)+75*(x>30 & x<68 & y>20 & y<72));
fig=uifigure('Name','Paired algorithm comparison','Position',[100 100 1100 740]);
grid=uigridlayout(fig,[4 2]);grid.RowHeight={72,'1x',240,54};grid.ColumnWidth={'1x','1x'};
controls=uigridlayout(grid,[2 4]);controls.Layout.Row=1;controls.Layout.Column=[1 2];
controls.RowHeight={22,30};controls.ColumnWidth={'1x','1x','1x',120};
labels={'Noise model','FFT cutoff (cyc/px)','Reference fixture','Experiment'};
for k=1:4
    q=uilabel(controls,'Text',labels{k});q.Layout.Row=1;q.Layout.Column=k;
end
kind=uidropdown(controls,'Items',{'impulse','gaussian'},'Value','impulse','Tag','CompareKind');
kind.Layout.Row=2;kind.Layout.Column=1;
cutoff=uieditfield(controls,'numeric','Limits',[.005 .5],'Value',.08,'Tag','CompareCutoff');
cutoff.Layout.Row=2;cutoff.Layout.Column=2;
fixture=uidropdown(controls,'Items',{'Ramp and edges','Texture'},'Tag','CompareFixture');
fixture.Layout.Row=2;fixture.Layout.Column=3;
run=uibutton(controls,'Text','Compare','Tag','CompareRun');run.Layout.Row=2;run.Layout.Column=4;
quality=uiaxes(grid,'Tag','CompareQuality');quality.Layout.Row=2;quality.Layout.Column=1;
timing=uiaxes(grid,'Tag','CompareTiming');timing.Layout.Row=2;timing.Layout.Column=2;
report=uitable(grid,'Tag','CompareReport');report.Layout.Row=3;report.Layout.Column=[1 2];
note=uilabel(grid,'Text','Select parameters and press Compare. Three seeds, two strengths, three timing repeats.','WordWrap','on','Tag','CompareStatus');
note.Layout.Row=4;note.Layout.Column=[1 2];
run.ButtonPushedFcn=@(~,~)experiment();
    function experiment()
        run.Enable='off';
        restore=onCleanup(@()enableRun());
        try
            if strcmp(kind.Value,'impulse'),levels=[.04 .12];else,levels=[8 24];end
            if strcmp(fixture.Value,'Texture')
                ref=uint8(round(128+45*sin(2*pi*x/12)+35*cos(2*pi*y/9)));
            else,ref=reference;end
            [s,~]=pixelCompareAlgorithms(ref,kind.Value,levels,[17 23 31],cutoff.Value,3);
            report.Data=s;
            cla(quality);bar(quality,reshape(s.Mean_MSE,4,[])');
            quality.XTick=1:numel(levels);quality.XTickLabel=string(levels);
            title(quality,'Mean MSE — lower is better');xlabel(quality,'Noise strength');ylabel(quality,'Intensity squared');
            legend(quality,cellstr(s.Method(1:4)),'Location','best');
            cla(timing);times=reshape(s.Median_filter_ms,4,[]);
            bar(timing,times(2:4,:)');timing.XTick=1:numel(levels);timing.XTickLabel=string(levels);
            title(timing,'Median warmed filter time');xlabel(timing,'Noise strength');ylabel(timing,'ms');
            legend(timing,cellstr(s.Method(2:4)),'Location','best');
            note.Text=sprintf('%s | %s | seeds 17,23,31 | 3 repeats | FFT fc %.3f. Timings are local and variable; baseline has no filter time. No universal best filter.',fixture.Value,kind.Value,cutoff.Value);
        catch e
            report.Data=table();cla(quality);cla(timing);
            note.Text=['Comparison failed: ' e.message];
        end
    end
    function enableRun()
        if isvalid(run),run.Enable='on';end
    end
end
