function fig=pixelNoiseDemo()
% Independent synthetic demonstration; does not modify the loaded image.
[x,y]=meshgrid(0:127,0:127);
reference=uint8(50+round(90*x/127)+70*(x>48 & x<96 & y>32 & y<96));
[report,images]=pixelNoiseLab(reference,'impulse',0.08,17);
fig=uifigure('Name','Controlled noise research | impulse p=0.08, seed=17','Position',[120 120 1050 680]);
grid=uigridlayout(fig,[3 3]);
grid.RowHeight={'1x','1x',150};
grid.ColumnWidth={'1x','1x','1x'};
labels={'Reference','Noisy','Gaussian sigma 1','Median 3x3','FFT low-pass'};
allImages=[{reference},images];
for k=1:5
    ax=uiaxes(grid);
    ax.Layout.Row=ceil(k/3);ax.Layout.Column=mod(k-1,3)+1;
    imshow(allImages{k},'Parent',ax);title(ax,labels{k});
end
note=uilabel(grid,'Text','Known reference. Higher PSNR/SSIM is not a universal perceptual ranking. Fixed parameters, different boundary conditions.','WordWrap','on');
note.Layout.Row=2;note.Layout.Column=3;
t=uitable(grid,'Data',report);t.Layout.Row=3;t.Layout.Column=[1 3];
end
