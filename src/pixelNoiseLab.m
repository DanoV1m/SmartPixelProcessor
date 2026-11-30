function [report,images]=pixelNoiseLab(reference,kind,strength,seed,cutoff)
% Reproducible full-reference noise experiment, no global RNG mutation.
% Gaussian strength = standard deviation in uint8 intensity units before
% clipping. Impulse strength = corruption probability per channel sample.
if nargin<5,cutoff=0.08;end
validateattributes(cutoff,{'numeric'},{'scalar','real','finite','>=',0.005,'<=',0.5});
pixelValidate(reference);
if numel(reference)>1000000 || min(size(reference,1),size(reference,2))<16
    error('SmartPixel:NoiseLabSize','Noise lab requires >=16x16 and <=1 million channel samples.');
end
kind=validatestring(kind,{'gaussian','impulse'});
validateattributes(seed,{'numeric'},{'scalar','real','finite','integer','>=',0,'<=',4294967295});
validateattributes(strength,{'numeric'},{'scalar','real','finite','nonnegative'});
if (strcmp(kind,'gaussian') && strength>100) || (strcmp(kind,'impulse') && strength>1)
    error('SmartPixel:NoiseStrength','Gaussian sigma <=100; impulse probability <=1.');
end
stream=RandStream('mt19937ar','Seed',double(seed));
if strcmp(kind,'gaussian')
    noisy=uint8(round(min(max(double(reference)+double(strength)*randn(stream,size(reference)),0),255)));
else
    u=rand(stream,size(reference));
    noisy=reference;
    noisy(u<strength/2)=0;
    noisy(u>=strength/2 & u<strength)=255;
end
images={noisy,pixelFilter(noisy,'Gaussian'),pixelFilter(noisy,'Median'),pixelProcess(noisy,Filter="FFT low-pass",Cutoff=cutoff)};
method=["Noisy";"Gaussian sigma 1";"Median 3x3";string(sprintf("FFT low-pass fc %.3f",cutoff))];
mse=zeros(4,1);rmse=mse;mae=mse;psnrDb=mse;ssimScore=mse;
for k=1:4
    [psnrDb(k),ssimScore(k),m]=pixelQuality(reference,images{k});
    mse(k)=m.MSE;rmse(k)=m.RMSE;mae(k)=m.MAE;
end
report=table(method,mse,rmse,mae,psnrDb,ssimScore,'VariableNames',{'Method','MSE','RMSE','MAE','PSNR_dB','SSIM'});
end
