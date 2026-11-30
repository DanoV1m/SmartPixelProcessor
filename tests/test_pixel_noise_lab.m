classdef test_pixel_noise_lab < matlab.unittest.TestCase
 methods(TestClassSetup)
  function paths(~)
   addpath(fullfile(fileparts(mfilename('fullpath')),'..','src'));
  end
 end
 methods(Test)
  function deterministic(t)
   x=uint8(ones(32)*128);
   [a,ia]=pixelNoiseLab(x,'gaussian',15,17);
   [b,ib]=pixelNoiseLab(x,'gaussian',15,17);
   t.verifyEqual(a,b);t.verifyEqual(ia,ib);
   [~,ic]=pixelNoiseLab(x,'gaussian',15,18);
   t.verifyNotEqual(ia{1},ic{1});
  end
  function noGlobalRngMutation(t)
   before=rng;
   pixelNoiseLab(uint8(ones(32)*128),'impulse',.1,17);
   t.verifyEqual(rng,before);
  end
  function zeroNoise(t)
   x=uint8(ones(32)*100);
   for kind={'gaussian','impulse'}
    [r,im]=pixelNoiseLab(x,kind{1},0,0);
    t.verifyEqual(im{1},x);t.verifyEqual(r.MSE(1),0);t.verifyEqual(r.PSNR_dB(1),Inf);
   end
  end
  function fullImpulse(t)
   [~,im]=pixelNoiseLab(uint8(ones(32)*128),'impulse',1,17);
   t.verifyTrue(all(ismember(im{1}(:),uint8([0 255]))));
  end
  function medianImprovesControlledFixture(t)
   x=uint8(ones(64)*128);
   r=pixelNoiseLab(x,'impulse',.08,17);
   t.verifyLessThan(r.MSE(3),r.MSE(1));
  end
  function rgbAndMetrics(t)
   x=uint8(cat(3,ones(32)*60,ones(32)*110,ones(32)*180));
   [r,im]=pixelNoiseLab(x,'gaussian',10,17);
   t.verifySize(r,[4 6]);t.verifySize(im{1},size(x));
   d=double(x)-double(im{1});m=mean(d(:).^2);
   t.verifyEqual(r.MSE(1),m,'AbsTol',1e-12);
   t.verifyEqual(r.RMSE(1),sqrt(m),'AbsTol',1e-12);
   t.verifyEqual(r.PSNR_dB(1),10*log10(255^2/m),'AbsTol',1e-12);
  end
  function invalidInputs(t)
   x=uint8(ones(32)*100);
   t.verifyError(@()pixelNoiseLab(x,'impulse',1.1,1),'SmartPixel:NoiseStrength');
   t.verifyError(@()pixelNoiseLab(x,'gaussian',101,1),'SmartPixel:NoiseStrength');
   t.verifyError(@()pixelNoiseLab(zeros(15,32,'uint8'),'gaussian',1,1),'SmartPixel:NoiseLabSize');
  end
 end
end
