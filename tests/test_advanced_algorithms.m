classdef test_advanced_algorithms < matlab.unittest.TestCase
 methods(TestClassSetup)
  function paths(~)
   addpath(fullfile(fileparts(mfilename('fullpath')),'..','src'));
  end
 end
 methods(Test)
  function wienerReference(t)
   x=uint8(reshape(mod(0:255,91),16,16));
   y=pixelAdvanced(x,"Adaptive Wiener",Window=3,NoiseVariance=16);
   expected=uint8(round(min(max(wiener2(double(x),[3 3],16),0),255)));
   t.verifyEqual(y,expected);
   rgb=cat(3,x,x,x);
   t.verifyEqual(pixelAdvanced(rgb,"Adaptive Wiener",Window=3,NoiseVariance=16),cat(3,y,y,y));
  end
  function otsuKnownMask(t)
   x=uint8([zeros(16,8),ones(16,8)*200]);
   expected=uint8([zeros(16,8),ones(16,8)*255]);
   t.verifyEqual(pixelAdvanced(x,"Otsu mask"),expected);
   t.verifyEqual(pixelAdvanced(cat(3,x,x,x),"Otsu mask"),expected);
   t.verifyEqual(pixelAdvanced(uint8(ones(16)*80),"Otsu mask"),zeros(16,'uint8'));
  end
  function identityPSF(t)
   x=uint8(reshape(0:255,16,16));
   y=pixelAdvanced(x,"Regularized restoration",PSF=1,Lambda=.25);
   t.verifyEqual(y,uint8(round(double(x)/1.25)));
  end
  function restorationReference(t)
   x=uint8(reshape(mod(0:255,71),16,16));
   p=ones(3)/9;L=.01;
   H=psf2otf(p,size(x));
   expected=real(ifft2(fft2(double(x)).*conj(H)./(abs(H).^2+L)));
   t.verifyEqual(pixelAdvanced(x,"Regularized restoration",PSF=p,Lambda=L),uint8(round(min(max(expected,0),255))));
  end
  function comparisonContract(t)
   x=uint8(ones(16)*100);y=x;y(8,8)=255;
   a=pixelCompareAdvanced(x,y,"Noise");
   t.verifyEqual(height(a),3);
   t.verifyEqual(a.MSE(1),155^2/256,'AbsTol',1e-12);
   t.verifyLessThan(a.MSE(2),a.MSE(1));
   t.verifyTrue(all(isfinite(a.Median_ms)&a.Median_ms>=0));
   b=pixelCompareAdvanced(x,x,"Blur",PSF=1,Lambda=.01);
   t.verifyEqual(height(b),2);
   t.verifyTrue(isinf(b.PSNR_dB(1)));
  end
  function experimentWindow(t)
   app=SmartPixelProcessorApp;
   t.addTeardown(@()delete(app));
   t.verifyNotEmpty(findobj(app.UIFigure,'Tag','AdvancedResearchButton'));
   fig=pixelAdvancedDemo();
   t.addTeardown(@()delete(fig));
   mode=findobj(fig,'Tag','AdvancedMode');
   run=findobj(fig,'Tag','AdvancedRun');
   report=findobj(fig,'Tag','AdvancedReport');
   status=findobj(fig,'Tag','AdvancedStatus');
   cb=run.ButtonPushedFcn;
   for item={'Adaptive denoising','Otsu segmentation','Known-PSF restoration'}
    mode.Value=item{1};cb(run,[]);
    t.verifyFalse(contains(status.Text,'Experiment failed'));
    t.verifyNotEmpty(report.Data);
    t.verifyEqual(string(run.Enable),"on");
    t.verifyNotEmpty(findobj(findobj(fig,'Tag','AdvancedOutput'),'Type','image'));
    if strcmp(item{1},'Otsu segmentation')
     t.verifyGreaterThan(report.Data.ForegroundFraction,0);
     t.verifyLessThan(report.Data.ForegroundFraction,1);
    else
     t.verifyTrue(all(isfinite(report.Data.Median_ms)));
     fprintf('V8 %s timing ms: %s\n',item{1},mat2str(report.Data.Median_ms',5));
    end
   end
  end
  function validation(t)
   x=zeros(16,'uint8');
   t.verifyError(@()pixelAdvanced(x,"Regularized restoration",PSF=zeros(3)),'SmartPixel:AdvancedPSF');
   t.verifyError(@()pixelAdvanced(x,"Regularized restoration",PSF=[1 -1]),'SmartPixel:AdvancedPSF');
   t.verifyError(@()pixelAdvanced(zeros(3,'uint8'),"Adaptive Wiener",Window=5),'SmartPixel:AdvancedWindow');
   t.verifyError(@()pixelAdvanced(zeros(1001,1000,3,'uint8'),"Otsu mask"),'SmartPixel:AdvancedSize');
   t.verifyError(@()pixelCompareAdvanced(x,zeros(17,'uint8'),"Noise"),'SmartPixel:AdvancedCompareSize');
  end
 end
end
