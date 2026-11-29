function result=pixelEnhance(image,mode)
% Flat 3x3 grayscale morphology per channel; equalization on grayscale only.
pixelValidate(image);
mode=validatestring(mode,{'Opening','Closing','Equalize (gray)','CLAHE (gray)'});
if any(strcmp(mode,{'Equalize (gray)','CLAHE (gray)'}))
    if size(image,3)==3,image=rgb2gray(image);end
    if strcmp(mode,'Equalize (gray)')
        result=histeq(image,256);
    else
        if min(size(image,1),size(image,2))<8
            error('SmartPixel:SmallImage','CLAHE requires at least 8 pixels per dimension.');
        end
        result=adapthisteq(image,'NumTiles',[8 8],'ClipLimit',0.01);
    end
else
    result=image;
    se=strel('square',3);
    for c=1:size(image,3)
        if strcmp(mode,'Opening'),result(:,:,c)=imopen(image(:,:,c),se);
        else,result(:,:,c)=imclose(image(:,:,c),se);end
    end
end
end
