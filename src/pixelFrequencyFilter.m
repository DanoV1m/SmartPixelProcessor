function [result,response] = pixelFrequencyFilter(image,cutoff)
% Gaussian radial low-pass; cutoff in cycles/pixel at gain exp(-1/2).
% Periodic boundaries; floating-point output before quantization.
pixelValidate(image);
validateattributes(cutoff,{'numeric'},{'scalar','real','finite','positive','<=',0.5});
[h,w,channels]=size(image);
fy=ifftshift((-floor(h/2):ceil(h/2)-1)/h);
fx=ifftshift((-floor(w/2):ceil(w/2)-1)/w);
response=exp(-(fy(:).^2+fx.^2)/(2*double(cutoff)^2));
result=zeros(size(image),'double');
for c=1:channels
    result(:,:,c)=real(ifft2(fft2(double(image(:,:,c))).*response));
end
end
