classdef test_pixel_research_v2 < matlab.unittest.TestCase
 methods(TestClassSetup)
  function paths(~)
   addpath(fullfile(fileparts(mfilename('fullpath')),'..','src'));
  end
 end
 methods(Test)
  function complementary(t)
   x=uint8(reshape(mod(0:104,19)*10,7,5,3));
   [lo,L]=pixelFrequencyFilter(x,.17);
   [hi,H]=pixelFrequencyFilter(x,.17,'high');
   t.verifyEqual(lo+hi,double(x),'AbsTol',1e-10);
   t.verifyEqual(L+H,ones(7,5),'AbsTol',1e-14);
  end
  function highpassDc(t)
   x=uint8(ones(7,5)*100);
   t.verifyEqual(pixelFrequencyFilter(x,.1,'high'),zeros(7,5),'AbsTol',1e-10);
   t.verifyEqual(pixelProcess(x,Filter="FFT high-pass (offset)"),uint8(ones(7,5)*128));
  end
  function openingRemovesImpulse(t)
   x=zeros(9,9,'uint8');x(5,5)=255;
   t.verifyEqual(pixelEnhance(x,'Opening'),zeros(9,9,'uint8'));
  end
  function closingFillsHole(t)
   x=uint8(ones(9,9)*255);x(5,5)=0;
   y=pixelEnhance(x,'Closing');t.verifyEqual(y(5,5),uint8(255));
  end
  function morphologyIdempotence(t)
   rng(17);x=uint8(randi([0,255],15,13,3));
   for mode={'Opening','Closing'}
    y=pixelEnhance(x,mode{1});
    t.verifyEqual(pixelEnhance(y,mode{1}),y);
   end
  end
  function grayscaleEqualization(t)
   x=uint8(reshape(mod(0:767,256),16,16,3));
   y=pixelProcess(x,Filter="Equalize (gray)");
   t.verifySize(y,[16 16]);t.verifyClass(y,'uint8');
   t.verifyEqual(y,histeq(rgb2gray(x),256));
  end
  function claheContract(t)
   x=uint8(reshape(0:255,16,16));y=pixelProcess(x,Filter="CLAHE (gray)");
   t.verifySize(y,[16 16]);t.verifyClass(y,'uint8');
   t.verifyError(@()pixelEnhance(zeros(7,8,'uint8'),'CLAHE (gray)'),'SmartPixel:SmallImage');
  end
  function knownMetrics(t)
   x=zeros(16,16,'uint8');y=uint8(ones(16,16)*10);
   [p,~,m]=pixelQuality(x,y);
   t.verifyEqual(m.MSE,100);t.verifyEqual(m.RMSE,10);t.verifyEqual(m.MAE,10);
   t.verifyEqual(p,20*log10(25.5),'AbsTol',1e-12);
  end
 end
end
