function [mask, components, report, features] = pixelOptimize(image, opts)
% Compare a bounded set of bright-object segmentation methods.
arguments
    image
    opts.Reference = []
    opts.MinArea (1,1) double {mustBeInteger,mustBePositive,mustBeFinite} = 4
    opts.Connectivity (1,1) double {mustBeMember(opts.Connectivity,[4 8])} = 8
end
pixelValidate(image);
if numel(image)>3000000 || min(size(image,1),size(image,2))<9
    error('SmartPixel:OptimizationSize','Use images at least 9x9 with at most 3 million channel samples.');
end
gray=image;
if size(image,3)==3
    gray=rgb2gray(image);
end
reference=opts.Reference;
if ~isempty(reference) && (~islogical(reference) || ~isequal(size(reference),size(gray)))
    error('SmartPixel:OptimizationReference','Reference must be a same-size logical foreground mask.');
end
smooth=imboxfilt(double(gray),9,'Padding','replicate');
illumination=(max(smooth(:))-min(smooth(:)))/255;
detail=mean(abs(double(gray(:))-smooth(:)))/255;
% A slow background gradient has a large local-mean range relative to residual detail.
features=struct('LocalMeanRange',illumination,'MeanLocalResidual',detail, ...
    'PreferAdaptive',illumination > .15 && illumination > 6*detail);
Method=["Global Otsu";"Adaptive";"Adaptive";"Adaptive"];
Sensitivity=[NaN;.35;.5;.65];
IoU=nan(4,1);
Median_ms=zeros(4,1);
Count=zeros(4,1);
masks=cell(4,1);
flat=all(gray(:)==gray(1));
for k=1:4
    masks{k}=segment(k);
    times=zeros(1,3);
    for r=1:3
        start=tic;
        segment(k);
        times(r)=1000*toc(start);
    end
    Median_ms(k)=median(times);
    cc=bwconncomp(masks{k},opts.Connectivity);
    Count(k)=cc.NumObjects;
    if ~isempty(reference)
        unionArea=nnz(masks{k}|reference);
        IoU(k)=1;
        if unionArea>0
            IoU(k)=nnz(masks{k}&reference)/unionArea;
        end
    end
end
chosen=1;
if features.PreferAdaptive
    chosen=3;
end
FeatureChoice=(1:4)'==chosen;
if ~isempty(reference)
    % Deterministic tie-break in favor of the feature-based choice, then grid order.
    best=find(IoU==max(IoU));
    if ~ismember(chosen,best)
        chosen=best(1);
    end
end
Selected=(1:4)'==chosen;
report=table(Method,Sensitivity,IoU,Median_ms,Count,FeatureChoice,Selected);
mask=masks{chosen};
components=regionprops(bwconncomp(mask,opts.Connectivity),'Area','BoundingBox','Centroid');

    function candidate=segment(k)
        if flat
            candidate=false(size(gray));
        elseif k==1
            candidate=imbinarize(gray,graythresh(gray));
        else
            threshold=adaptthresh(gray,Sensitivity(k),'ForegroundPolarity','bright');
            candidate=imbinarize(gray,threshold);
        end
        candidate=bwareaopen(candidate,opts.MinArea,opts.Connectivity);
    end
end
