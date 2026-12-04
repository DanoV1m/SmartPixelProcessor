function study = pixelFilterStudy(reference, noiseType, strength, seed)
% Compare the repository's Gaussian and median filters on one noisy reference.
% Strength is sigma in 8-bit levels for gaussian or a percent for impulse.
validateattributes(reference,{'uint8'},{'nonempty','real'});
if ~(ismatrix(reference) || (ndims(reference)==3 && size(reference,3)==3))
    error('SmartPixel:InvalidReference','Expected a uint8 grayscale or RGB reference.');
end
if any([size(reference,1) size(reference,2)] < 16)
    error('SmartPixel:ReferenceTooSmall','The reference must be at least 16 by 16.');
end
noiseType = validatestring(noiseType,{'gaussian','impulse'});
validateattributes(strength,{'numeric'},{'scalar','real','finite','>=',0,'<=',100});
validateattributes(seed,{'numeric'},{'scalar','real','finite','integer','>=',0,'<=',2^32-1});

stream = RandStream('mt19937ar','Seed',double(seed));
switch noiseType
    case 'gaussian'
        raw = double(reference)+double(strength).*randn(stream,size(reference));
        noisy = uint8(round(min(255,max(0,raw))));
    case 'impulse'
        draws = rand(stream,size(reference,1),size(reference,2));
        density = double(strength)/100;
        pepper = draws < density/2;
        salt = draws >= density/2 & draws < density;
        noisy = reference;
        for channel = 1:size(reference,3)
            plane = reference(:,:,channel);
            plane(pepper) = 0;
            plane(salt) = 255;
            noisy(:,:,channel) = plane;
        end
end

gaussian = pixelFilter(noisy,'Gaussian');
median = pixelFilter(noisy,'Median');
[p0,s0] = pixelQuality(reference,noisy);
[pg,sg] = pixelQuality(reference,gaussian);
[pm,sm] = pixelQuality(reference,median);
study.noisy = noisy;
study.gaussian = gaussian;
study.median = median;
study.metrics = [p0 s0; pg sg; pm sm];
study.noiseType = noiseType;
study.strength = strength;
study.seed = seed;
end
