function image = pixelLoadValidated(filename)
% Metadata preflight limits decoded dimensions; not a decoder sandbox.
info=imfinfo(filename);
if numel(info)~=1
    error('SmartPixel:MultiFrame','Only single-frame images are supported.');
end
if info.Width<1 || info.Height<1 || double(info.Width)*double(info.Height)*3>16000000
    error('SmartPixel:ImageTooLarge','Image exceeds conservative decoded size limit.');
end
[image,map]=imread(filename);
if ~isempty(map),image=ind2rgb(image,map);end
if ~(ismatrix(image) || (ndims(image)==3 && size(image,3)==3))
    error('SmartPixel:InvalidImage','Expected grayscale or RGB.');
end
image=im2uint8(image);
pixelValidate(image);
end
