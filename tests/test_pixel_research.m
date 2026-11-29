classdef test_pixel_research < matlab.unittest.TestCase
    methods(TestClassSetup)
        function pathSetup(~)
            addpath(fullfile(fileparts(mfilename('fullpath')),'..','src'));
        end
    end
    methods(Test)
        function noOp(t)
            img=uint8(reshape(0:23,2,4,3));
            t.verifyEqual(pixelProcess(img),img);
        end
        function grayscale(t)
            img=reshape(uint8([255 0 0]),1,1,3);
            t.verifyEqual(pixelProcess(img,Grayscale=true),uint8(76));
        end
        function clipping(t)
            t.verifyEqual(pixelProcess(uint8([0 50 255]),Brightness=100,Contrast=50),uint8([100 200 255]));
        end
        function validation(t)
            t.verifyError(@()pixelValidate(double([1 2])),'SmartPixel:InvalidImage');
            t.verifyError(@()pixelValidate(zeros(2,2,4,'uint8')),'SmartPixel:InvalidImage');
            t.verifyError(@()pixelValidate(zeros(4001,4000,'uint8')),'SmartPixel:ImageTooLarge');
        end
        function dcPreserved(t)
            [actual,h]=pixelFrequencyFilter(uint8(ones(7,5,3)*128),0.08);
            t.verifyEqual(actual,ones(7,5,3)*128,'AbsTol',1e-10);
            t.verifyEqual(h(1,1),1,'AbsTol',1e-14);
        end
        function checkerboard(t)
            [x,y]=meshgrid(0:7,0:7);
            image=uint8(128+100*(-1).^(x+y));
            cutoff=0.2;
            expected=128+100*exp(-0.5/(2*cutoff^2))*(-1).^(x+y);
            t.verifyEqual(pixelFrequencyFilter(image,cutoff),expected,'AbsTol',1e-10);
        end
        function directDftOracle(t)
            x=double(reshape(uint8([0 12 200 255 1 3 4 8 10 20 30 40 80 90 100]),3,5));
            h=size(x,1);w=size(x,2);fc=.17;
            A=exp(-2i*pi*(0:h-1)'*(0:h-1)/h);B=exp(-2i*pi*(0:w-1)'*(0:w-1)/w);
            F=A*x*B.';
            fy=min(0:h-1,h-(0:h-1))/h;fx=min(0:w-1,w-(0:w-1))/w;
            H=exp(-(fy(:).^2+fx.^2)/(2*fc^2));
            expected=real(A'*(F.*H)*conj(B))/(h*w);
            t.verifyEqual(pixelFrequencyFilter(uint8(x),fc),expected,'AbsTol',1e-10);
        end
        function channelsIndependent(t)
            image=uint8(cat(3,ones(5,7)*20,ones(5,7)*100,ones(5,7)*200));
            t.verifyEqual(pixelFrequencyFilter(image,.1),double(image),'AbsTol',1e-10);
        end
        function quantizedOutput(t)
            x=uint8(reshape(0:63,8,8)); y=pixelProcess(x,Filter="FFT low-pass");
            t.verifyClass(y,'uint8');t.verifySize(y,size(x));
            t.verifyEqual(y,uint8(round(min(max(pixelFrequencyFilter(x,.08),0),255))));
        end
        function singleFrameRoundTrip(t)
            folder=tempname;mkdir(folder);t.addTeardown(@()rmdir(folder,'s'));
            name=fullfile(folder,'test.png');x=uint8(reshape(0:63,8,8));imwrite(x,name);
            t.verifyEqual(pixelLoadValidated(name),x);
        end
    end
end
