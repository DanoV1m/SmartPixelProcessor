classdef test_algorithm_comparison < matlab.unittest.TestCase
 methods(TestClassSetup)
  function paths(~)
   addpath(fullfile(fileparts(mfilename('fullpath')),'..','src'));
  end
 end
 methods(Test)
  function pairedOracle(t)
   x=uint8(reshape(mod(0:1023,251),32,32));
   [s,r]=pixelCompareAlgorithms(x,'gaussian',[8 24],[17 23],.12,2);
   t.verifySize(s,[8 8]);t.verifySize(r,[16 9]);
   for strength=[8 24]
    for seed=[17 23]
     a=pixelNoiseLab(x,'gaussian',strength,seed,.12);
     mask=r.Strength==strength & r.Seed==seed;
     t.verifyEqual(r.MSE(mask),a.MSE);t.verifyEqual(r.SSIM(mask),a.SSIM);
    end
   end
  end
  function aggregation(t)
   x=uint8(ones(32)*100);
   [s,r]=pixelCompareAlgorithms(x,'impulse',[0 .1],[17 23],.08,2);
   t.verifyTrue(all(s.Cases==2));
   t.verifyTrue(all(isinf(s.Pooled_PSNR_dB(s.Strength==0))));
   for i=1:height(s)
    mask=r.Strength==s.Strength(i) & r.Method==s.Method(i);
    m=mean(r.MSE(mask));
    t.verifyEqual(s.Mean_MSE(i),m,'AbsTol',1e-12);
    t.verifyEqual(s.Mean_SSIM(i),mean(r.SSIM(mask)),'AbsTol',1e-12);
    if m>0,t.verifyEqual(s.Pooled_PSNR_dB(i),10*log10(255^2/m),'AbsTol',1e-12);end
   end
  end
  function timingContract(t)
   [s,r]=pixelCompareAlgorithms(uint8(ones(32)*100),'impulse',.1,[1 2],.08,3);
   base=r.Method=="Noisy";
   t.verifyTrue(all(isnan(r.Filter_ms(base))));
   t.verifyTrue(all(isfinite(r.Filter_ms(~base)) & r.Filter_ms(~base)>=0));
   for i=2:4
    t.verifyEqual(s.Median_filter_ms(i),median(r.Filter_ms(r.Method==s.Method(i))));
   end
  end
  function deterministicQuality(t)
   x=uint8(reshape(mod(0:3071,251),32,32,3));before=rng;
   [a,b]=pixelCompareAlgorithms(x,'impulse',.1,[17 23],.08,2);
   [c,d]=pixelCompareAlgorithms(x,'impulse',.1,[17 23],.08,2);
   t.verifyEqual(a(:,1:7),c(:,1:7));t.verifyEqual(b(:,1:8),d(:,1:8));
   t.verifyEqual(rng,before);
  end
  function invalidCases(t)
   x=uint8(ones(32)*100);
   t.verifyError(@()pixelCompareAlgorithms(x,'impulse',[.1 .1],1,.08,2),'SmartPixel:ComparisonCases');
   t.verifyError(@()pixelCompareAlgorithms(x,'impulse',[.1 .2 .3 .4],1:4,.08,2),'SmartPixel:ComparisonCases');
   t.verifyError(@()pixelCompareAlgorithms(x,'impulse',1.1,1,.08,2),'SmartPixel:NoiseStrength');
   t.verifyError(@()pixelCompareAlgorithms(zeros(513,512,'uint8'),'impulse',.1,1,.08,2),'SmartPixel:ComparisonSize');
  end
  function controlledMedian(t)
   s=pixelCompareAlgorithms(uint8(ones(64)*128),'impulse',.08,[17 23 31],.08,2);
   t.verifyLessThan(s.Mean_MSE(3),s.Mean_MSE(1));
  end
  function comparisonWindow(t)
   fig=pixelComparisonDemo();t.addTeardown(@()delete(fig));
   kind=findobj(fig,'Tag','CompareKind');kind.Value='gaussian';
   fixture=findobj(fig,'Tag','CompareFixture');fixture.Value='Texture';
   button=findobj(fig,'Tag','CompareRun');cb=button.ButtonPushedFcn;cb(button,[]);
   report=findobj(fig,'Tag','CompareReport');note=findobj(fig,'Tag','CompareStatus');
   t.verifySize(report.Data,[8 8]);t.verifyEqual(unique(report.Data.Strength),[8;24]);
   t.verifyTrue(contains(note.Text,'Texture'));t.verifyEqual(string(button.Enable),"on");
   t.verifyNotEmpty(findobj(fig,'Type','bar'));
  end
 end
end
