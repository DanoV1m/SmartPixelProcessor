function [summary,trials]=pixelCompareAlgorithms(reference,kind,strengths,seeds,cutoff,repeats)
% Paired experiment on the same noisy image for each strength/seed.
% Time is median of repeated warmed filter calls, excludes noise and metrics.
pixelValidate(reference);
if numel(reference)>262144 || min(size(reference,1),size(reference,2))<16
    error('SmartPixel:ComparisonSize','Expected >=16x16 and <=262144 channel samples.');
end
kind=validatestring(kind,{'gaussian','impulse'});
validateattributes(strengths,{'numeric'},{'vector','nonempty','real','finite','nonnegative'});
validateattributes(seeds,{'numeric'},{'vector','nonempty','real','finite','integer','>=',0,'<=',4294967295});
validateattributes(cutoff,{'numeric'},{'scalar','real','finite','>=',0.005,'<=',0.5});
validateattributes(repeats,{'numeric'},{'scalar','real','finite','integer','>=',2,'<=',5});
strengths=double(strengths(:));seeds=double(seeds(:));
if numel(strengths)*numel(seeds)>12 || numel(unique(strengths))~=numel(strengths) || numel(unique(seeds))~=numel(seeds)
    error('SmartPixel:ComparisonCases','Use unique strengths and seeds, at most 12 paired cases.');
end
if (strcmp(kind,'gaussian') && any(strengths>100)) || (strcmp(kind,'impulse') && any(strengths>1))
    error('SmartPixel:NoiseStrength','Gaussian sigma <=100; impulse probability <=1.');
end
methods=["Noisy";"Gaussian sigma 1";"Median 3x3";"FFT low-pass"];
filters={@(x)pixelFilter(x,'Gaussian'),@(x)pixelFilter(x,'Median'),@(x)pixelProcess(x,Filter="FFT low-pass",Cutoff=cutoff)};
n=4*numel(strengths)*numel(seeds);
Strength=zeros(n,1);Seed=Strength;Method=strings(n,1);MSE=Strength;RMSE=Strength;MAE=Strength;PSNR_dB=Strength;SSIM=Strength;Filter_ms=nan(n,1);
idx=0;
for i=1:numel(strengths)
    for j=1:numel(seeds)
        [report,images]=pixelNoiseLab(reference,kind,strengths(i),seeds(j),cutoff);
        noisy=images{1};
        % The noise lab above provides one untimed warm-up per filter.
        % Rotate the timing order to reduce fixed-order effects.
        for k=1:4
            idx=idx+1;Strength(idx)=strengths(i);Seed(idx)=seeds(j);Method(idx)=methods(k);
            MSE(idx)=report.MSE(k);RMSE(idx)=report.RMSE(k);MAE(idx)=report.MAE(k);
            PSNR_dB(idx)=report.PSNR_dB(k);SSIM(idx)=report.SSIM(k);
        end
        elapsed=zeros(3,repeats);
        for r=1:repeats
            order=mod((0:2)+r+i+j-3,3)+1;
            for k=order
                timer=tic;result=filters{k}(noisy);elapsed(k,r)=1000*toc(timer);
                if ~isequal(result,images{k+1})
                    error('SmartPixel:ComparisonMismatch','Timed output differs from the quality measurement.');
                end
            end
        end
        Filter_ms(idx-2:idx)=median(elapsed,2);
    end
end
trials=table(Strength,Seed,Method,MSE,RMSE,MAE,PSNR_dB,SSIM,Filter_ms);
n=4*numel(strengths);
Strength=zeros(n,1);Method=strings(n,1);Cases=Strength;Mean_MSE=Strength;Pooled_PSNR_dB=Strength;Mean_SSIM=Strength;Mean_MAE=Strength;Median_filter_ms=nan(n,1);
idx=0;
for i=1:numel(strengths)
    for k=1:4
        idx=idx+1;Strength(idx)=strengths(i);Method(idx)=methods(k);
        mask=trials.Strength==strengths(i) & trials.Method==methods(k);
        Cases(idx)=nnz(mask);Mean_MSE(idx)=mean(trials.MSE(mask));
        if Mean_MSE(idx)==0,Pooled_PSNR_dB(idx)=Inf;else,Pooled_PSNR_dB(idx)=10*log10(255^2/Mean_MSE(idx));end
        Mean_SSIM(idx)=mean(trials.SSIM(mask));Mean_MAE(idx)=mean(trials.MAE(mask));
        if k>1,Median_filter_ms(idx)=median(trials.Filter_ms(mask));end
    end
end
summary=table(Strength,Method,Cases,Mean_MSE,Pooled_PSNR_dB,Mean_SSIM,Mean_MAE,Median_filter_ms);
end
