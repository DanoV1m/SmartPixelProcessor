function report=pixelCompareAdvanced(reference,degraded,kind,opts)
% Paired full-reference research comparison, same degraded input for each method.
arguments
 reference
 degraded
 kind (1,1) string {mustBeMember(kind,["Noise","Blur"])}
 opts.NoiseVariance (1,1) double {mustBeFinite,mustBeNonnegative}=25
 opts.PSF double {mustBeReal,mustBeFinite}=ones(3)/9
 opts.Lambda (1,1) double {mustBeFinite,mustBePositive}=.01
end
pixelValidate(reference);pixelValidate(degraded);
if ~isequal(size(reference),size(degraded))||numel(reference)>3000000||min(size(reference,1),size(reference,2))<9
 error('SmartPixel:AdvancedCompareSize','Expected equal-size images >=9x9, <=3 million samples.');
end
if kind=="Noise"
 Method=["Degraded";"Median";"Adaptive Wiener"];
 operations={@()degraded,@()pixelFilter(degraded,'Median'),@()pixelAdvanced(degraded,"Adaptive Wiener",NoiseVariance=opts.NoiseVariance)};
else
 Method=["Degraded";"Regularized restoration"];
 operations={@()degraded,@()pixelAdvanced(degraded,"Regularized restoration",PSF=opts.PSF,Lambda=opts.Lambda)};
end
n=numel(Method);MSE=zeros(n,1);PSNR_dB=MSE;SSIM=MSE;Median_ms=MSE;
for k=1:n
 y=operations{k}(); % warm up
 elapsed=zeros(1,3);
 for r=1:3
  q=tic;again=operations{k}();elapsed(r)=1000*toc(q);
  if ~isequal(y,again),error('SmartPixel:AdvancedMismatch','Repeated output differs.');end
 end
 [PSNR_dB(k),SSIM(k),m]=pixelQuality(reference,y);MSE(k)=m.MSE;
 Median_ms(k)=median(elapsed);
end
report=table(Method,MSE,PSNR_dB,SSIM,Median_ms);
end
