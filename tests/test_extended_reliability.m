classdef test_extended_reliability < matlab.unittest.TestCase
 methods(TestClassSetup)
  function paths(~)
   addpath(fullfile(fileparts(mfilename('fullpath')),'..','src'));
  end
 end
 methods(Test)
  function processMemory(t)
   % Linux process high-water mark includes MATLAB, JIT, tests and native allocations.
   t.assumeTrue(isunix && ~ismac && isfile('/proc/self/status'));
   x=uint8(ones(2000,2000,3)*127);
   [rss0,hwm0]=readMemory();
   for k=1:5
    y=pixelProcess(x);
    t.verifyEqual(y,x);
    y=pixelProcess(x,Brightness=1);
    t.verifyEqual(y,uint8(ones(size(x))*128));
   end
   clear y
   [rss1,hwm1]=readMemory();
   t.verifyGreaterThan(rss0,0);
   t.verifyGreaterThan(rss1,0);
   t.verifyGreaterThanOrEqual(hwm1,hwm0);
   fprintf('V7 MATLAB process RSS KiB before=%d after=%d HWM before=%d after=%d increase=%d\n',rss0,rss1,hwm0,hwm1,hwm1-hwm0);
  end
  function emptyApp(t)
   app=SmartPixelProcessorApp;
   t.addTeardown(@()delete(app));
   t.verifyEmpty(app.processImage());
   t.verifyError(@()app.saveImageFile('unused.png'),'SmartPixel:NoImage');
   cb=app.SaveButton.ButtonPushedFcn;cb(app.SaveButton,[]);
   t.verifyEqual(string(app.StatusLabel.Text),"No processed image available to save.");
  end
  function callbackWithImage(t)
   app=SmartPixelProcessorApp;
   t.addTeardown(@()delete(app));
   folder=tempname;mkdir(folder);t.addTeardown(@()rmdir(folder,'s'));
   x=uint8(reshape(mod(0:3071,251),32,32,3));
   name=fullfile(folder,'rgb.png');imwrite(x,name);app.loadImageFile(name);
   app.GrayscaleSwitch.Value='On';
   cb=app.GrayscaleSwitch.ValueChangedFcn;cb(app.GrayscaleSwitch,[]);
   t.verifyTrue(contains(app.QualityLabel.Text,'not comparable'));
   app.resetControls();
   t.verifyTrue(contains(app.QualityLabel.Text,'SSIM'));
   app.BrightnessSlider.Value=10;
   cb=app.BrightnessSlider.ValueChangedFcn;cb(app.BrightnessSlider,[]);
   output=fullfile(folder,'result.png');app.saveImageFile(output);
   t.verifyEqual(imread(output),uint8(min(double(x)+10,255)));
  end
  function imageFormats(t)
   folder=tempname;mkdir(folder);t.addTeardown(@()rmdir(folder,'s'));
   name=fullfile(folder,'indexed.png');
   imwrite(uint8([0 1;1 0]),[1 0 0;0 1 0],name);
   t.verifyEqual(pixelLoadValidated(name),uint8(cat(3,[255 0;0 255],[0 255;255 0],zeros(2))));
   name=fullfile(folder,'multi.tif');
   imwrite(uint8(ones(16)),name);
   imwrite(uint8(ones(16)*2),name,'WriteMode','append');
   t.verifyError(@()pixelLoadValidated(name),'SmartPixel:MultiFrame');
  end
 end
end
function [rss,hwm]=readMemory()
 f=fopen('/proc/self/status','r');
 assert(f>=0,'Cannot read process status');
 guard=onCleanup(@()fclose(f));
 raw=fread(f,Inf,'*char')';
 a=regexp(raw,'VmRSS:\s*(\d+)\s*kB','tokens','once');
 b=regexp(raw,'VmHWM:\s*(\d+)\s*kB','tokens','once');
 assert(~isempty(a)&&~isempty(b),'Missing Linux memory fields');
 rss=str2double(a{1});hwm=str2double(b{1});
end
