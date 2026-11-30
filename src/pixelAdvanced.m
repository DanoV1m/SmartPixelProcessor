function result=pixelAdvanced(image,mode,opts)
% V8 bounded, opt-in image research algorithms. uint8 inputs and outputs.
arguments
 image
 mode (1,1) string {mustBeMember(mode,["Adaptive Wiener","Otsu mask","Regularized restoration"])}
 opts.Window (1,1) double {mustBeMember(opts.Window,[3 5 7 9])}=5
 opts.NoiseVariance (1,1) double {mustBeFinite,mustBeNonnegative}=25
 opts.PSF double {mustBeReal,mustBeFinite}=ones(3)/9
 opts.Lambda (1,1) double {mustBeFinite,mustBePositive}=.01
end
pixelValidate(image);
if numel(image)>3000000
 error('SmartPixel:AdvancedSize','Advanced research limited to 3 million channel samples.');
end
switch mode
 case "Adaptive Wiener"
  if min(size(image,1),size(image,2))<opts.Window
   error('SmartPixel:AdvancedWindow','Window exceeds image dimensions.');
  end
  result=image;
  for c=1:size(image,3)
   result(:,:,c)=quantize(wiener2(double(image(:,:,c)),[opts.Window opts.Window],opts.NoiseVariance));
  end
 case "Otsu mask"
  gray=image;
  if size(gray,3)==3,gray=rgb2gray(gray);end
  if all(gray(:)==gray(1))
   result=zeros(size(gray),'uint8');
  else
   result=uint8(imbinarize(gray,graythresh(gray))).*uint8(255);
  end
 case "Regularized restoration"
  p=opts.PSF;
  if isempty(p)||~ismatrix(p)||any(p(:)<0)||any(size(p)>[size(image,1),size(image,2)])||any(size(p)>31)||~any(p(:)>0)
   error('SmartPixel:AdvancedPSF','Expected nonnegative nonzero PSF, <=31 and within image dimensions.');
  end
  p=p/max(p(:));p=p/sum(p(:));
  H=psf2otf(p,[size(image,1),size(image,2)]);
  W=conj(H)./(abs(H).^2+opts.Lambda);
  result=image;
  for c=1:size(image,3)
   result(:,:,c)=quantize(real(ifft2(fft2(double(image(:,:,c))).*W)));
  end
end
end
function y=quantize(x)
if ~all(isfinite(x(:))),error('SmartPixel:AdvancedNonfinite','Nonfinite result.');end
y=uint8(round(min(max(x,0),255)));
end
