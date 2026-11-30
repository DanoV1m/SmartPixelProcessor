classdef test_noise_controls < matlab.unittest.TestCase
 methods(TestClassSetup)
  function paths(~)
   addpath(fullfile(fileparts(mfilename('fullpath')),'..','src'));
  end
 end
 methods(Test)
  function defaultCutoffParity(t)
   x=uint8(reshape(mod(0:1023,251),32,32));
   [a,ia]=pixelNoiseLab(x,'impulse',.1,17);
   [b,ib]=pixelNoiseLab(x,'impulse',.1,17,.08);
   t.verifyEqual(a,b);t.verifyEqual(ia,ib);
  end
  function cutoffChangesOnlyFrequencyFilter(t)
   x=uint8(reshape(mod(0:1023,251),32,32));
   [a,ia]=pixelNoiseLab(x,'gaussian',10,17,.02);
   [b,ib]=pixelNoiseLab(x,'gaussian',10,17,.4);
   t.verifyEqual(ia(1:3),ib(1:3));t.verifyNotEqual(ia{4},ib{4});
   t.verifyEqual(a.MSE(1:3),b.MSE(1:3));t.verifyNotEqual(a.Method(4),b.Method(4));
   t.verifyEqual(ia{4},pixelProcess(ia{1},Filter="FFT low-pass",Cutoff=.02));
  end
  function invalidCutoff(t)
   x=uint8(ones(32)*100);
   for v=[0,.501,NaN,Inf]
    didThrow=false;
    try,pixelNoiseLab(x,'gaussian',1,17,v);catch,didThrow=true;end
    t.verifyTrue(didThrow);
   end
  end
  function interactiveControls(t)
   fig=pixelNoiseDemo();t.addTeardown(@()delete(fig));
   kind=findobj(fig,'Tag','NoiseKind');strength=findobj(fig,'Tag','NoiseStrength');
   seed=findobj(fig,'Tag','NoiseSeed');cutoff=findobj(fig,'Tag','NoiseCutoff');
   button=findobj(fig,'Tag','NoiseRun');report=findobj(fig,'Tag','NoiseReport');
   t.verifySize(report.Data,[4 6]);
   kind.Value='gaussian';cb=kind.ValueChangedFcn;cb(kind,[]);
   t.verifyEqual(strength.Limits,[0 100]);t.verifyEqual(strength.Value,15);
   seed.Value=23;cutoff.Value=.2;cb=button.ButtonPushedFcn;cb(button,[]);
   t.verifySize(report.Data,[4 6]);t.verifyEqual(report.Data.Method(4),"FFT low-pass fc 0.200");
   kind.Value='impulse';cb=kind.ValueChangedFcn;cb(kind,[]);
   t.verifyEqual(strength.Limits,[0 1]);t.verifyEqual(strength.Value,.08);
  end
 end
end
