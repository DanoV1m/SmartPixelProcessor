classdef test_performance_reliability < matlab.unittest.TestCase
    methods(TestClassSetup)
        function paths(~)
            addpath(fullfile(fileparts(mfilename('fullpath')),'..','src'));
        end
    end
    methods(Test)
        function allIntensityValues(t)
            x=uint8(reshape(0:255,16,16));
            t.verifyEqual(pixelProcess(x),x);
            rgb=cat(3,x,flipud(x),fliplr(x));
            t.verifyEqual(pixelProcess(rgb),rgb);
            gray=uint8(round(.299*double(rgb(:,:,1))+.587*double(rgb(:,:,2))+.114*double(rgb(:,:,3))));
            t.verifyEqual(pixelProcess(rgb,Grayscale=true),gray);
        end
        function affineOracle(t)
            x=uint8(reshape(0:255,16,16));
            for b=[-100 -1 0 1 100]
                for c=[-50 -1 0 1 50]
                    expected=uint8(round(min(max((1+c/50).*double(x)+b,0),255)));
                    t.verifyEqual(pixelProcess(x,Brightness=b,Contrast=c),expected);
                end
            end
        end
        function downstreamFilters(t)
            x=uint8(reshape(mod(0:3071,251),32,32,3));
            old=uint8(round(min(max(double(x),0),255)));
            for mode=["Gaussian","Median","Sharpen"]
                t.verifyEqual(pixelProcess(x,Filter=mode),pixelFilter(old,char(mode)));
            end
            lo=uint8(round(min(max(pixelFrequencyFilter(old,.12),0),255)));
            hi=uint8(round(min(max(pixelFrequencyFilter(old,.12,'high')+128,0),255)));
            t.verifyEqual(pixelProcess(x,Filter="FFT low-pass",Cutoff=.12),lo);
            t.verifyEqual(pixelProcess(x,Filter="FFT high-pass (offset)",Cutoff=.12),hi);
            for mode=["Opening","Closing","Equalize (gray)","CLAHE (gray)"]
                t.verifyEqual(pixelProcess(x,Filter=mode),pixelEnhance(old,char(mode)));
            end
            for mode=["Canny","Sobel"]
                expected=uint8(edge(im2double(rgb2gray(old)),char(mode))).*uint8(255);
                t.verifyEqual(pixelProcess(x,Edge=mode),expected);
            end
        end
        function repeatedLoad(t)
            for n=[16 256 512 1024]
                x=uint8(reshape(mod(0:n*n*3-1,251),n,n,3));
                t.verifyEqual(pixelProcess(x),legacyIdentity(x));
                before=zeros(1,5);after=before;
                for k=1:5
                    if mod(k,2)==1
                        q=tic; a=legacyIdentity(x);before(k)=toc(q);
                        q=tic; b=pixelProcess(x);after(k)=toc(q);
                    else
                        q=tic; b=pixelProcess(x);after(k)=toc(q);
                        q=tic; a=legacyIdentity(x);before(k)=toc(q);
                    end
                    t.verifyEqual(a,b);
                    t.verifyEqual(b,x);
                end
                fprintf('V7 RGB %dx%d legacy_identity_ms=%.3f candidate_pipeline_ms=%.3f repeats=5\n',n,n,1000*median(before),1000*median(after));
            end
        end
        function invalidInputs(t)
            t.verifyError(@()pixelProcess(double(1)),'SmartPixel:InvalidImage');
            t.verifyError(@()pixelProcess(zeros(2,2,4,'uint8')),'SmartPixel:InvalidImage');
            t.verifyError(@()pixelProcess(uint8([])),'SmartPixel:InvalidImage');
        end
    end
end
function y=legacyIdentity(x)
% Emulate old no-op pipeline body with validation and no downstream filter.
pixelValidate(x);
y=uint8(round(min(max(double(x),0),255)));
y=pixelFilter(y,'None');
end
