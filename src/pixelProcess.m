function output = pixelProcess(image,opts)
% Headless processing pipeline; same order as original maintained app.
arguments
    image
    opts.Brightness (1,1) double {mustBeReal,mustBeFinite,mustBeGreaterThanOrEqual(opts.Brightness,-100),mustBeLessThanOrEqual(opts.Brightness,100)} = 0
    opts.Contrast (1,1) double {mustBeReal,mustBeFinite,mustBeGreaterThanOrEqual(opts.Contrast,-50),mustBeLessThanOrEqual(opts.Contrast,50)} = 0
    opts.Grayscale (1,1) logical = false
    opts.Filter (1,1) string {mustBeMember(opts.Filter,["None","Gaussian","Median","Sharpen","FFT low-pass","FFT high-pass (offset)","Opening","Closing","Equalize (gray)","CLAHE (gray)"])} = "None"
    opts.Edge (1,1) string {mustBeMember(opts.Edge,["None","Canny","Sobel"])} = "None"
    opts.Cutoff (1,1) double {mustBeReal,mustBeFinite,mustBePositive,mustBeLessThanOrEqual(opts.Cutoff,0.5)} = 0.08
end
pixelValidate(image);
if opts.Grayscale && size(image,3)==3
    rgb=double(image);
    image=uint8(round(0.299*rgb(:,:,1)+0.587*rgb(:,:,2)+0.114*rgb(:,:,3)));
end
if opts.Contrast==0 && opts.Brightness==0
    output=image; % Validated uint8: affine identity is exact.
else
    output=uint8(round(min(max((1+opts.Contrast/50).*double(image)+opts.Brightness,0),255)));
end
if opts.Filter=="FFT low-pass"
    result=pixelFrequencyFilter(output,opts.Cutoff);
    output=uint8(round(min(max(result,0),255)));
elseif opts.Filter=="FFT high-pass (offset)"
    detail=pixelFrequencyFilter(output,opts.Cutoff,'high');
    output=uint8(round(min(max(detail+128,0),255)));
elseif any(opts.Filter==["Opening","Closing","Equalize (gray)","CLAHE (gray)"])
    output=pixelEnhance(output,char(opts.Filter));
else
    output=pixelFilter(output,char(opts.Filter));
end
if opts.Edge~="None"
    gray=output;
    if size(gray,3)==3,gray=rgb2gray(gray);end
    output=uint8(edge(im2double(gray),char(opts.Edge))).*uint8(255);
end
end
