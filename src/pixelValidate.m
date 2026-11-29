function pixelValidate(image)
% Explicit contract: uint8 grayscale or RGB, <= 16 million channel samples.
if ~isa(image,'uint8') || isempty(image) || ~isreal(image) || ...
        ~(ismatrix(image) || (ndims(image)==3 && size(image,3)==3))
    error('SmartPixel:InvalidImage','Expected nonempty uint8 grayscale or RGB image.');
end
if numel(image)>16000000
    error('SmartPixel:ImageTooLarge','Image exceeds 16 million channel samples.');
end
end
