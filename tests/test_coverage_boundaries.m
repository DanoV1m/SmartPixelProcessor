classdef test_coverage_boundaries < matlab.unittest.TestCase
 methods(TestClassSetup)
  function paths(~)
   addpath(fullfile(fileparts(mfilename('fullpath')),'..','src'));
  end
 end
 methods(Test)
  function rgbSpectrum(t)
   x=uint8(reshape(mod(0:767,251),16,16,3));
   expected=log1p(abs(fftshift(fft2(double(rgb2gray(x))))));
   t.verifyEqual(pixelSpectrum(x),expected,'AbsTol',1e-10);
   t.verifyError(@()pixelSpectrum(zeros(4,4,4)),'SmartPixel:InvalidImage');
  end
  function filterAndQualityInvalidShape(t)
   x=zeros(4,4,4,'uint8');
   t.verifyError(@()pixelFilter(x,'None'),'SmartPixel:InvalidImage');
   t.verifyError(@()pixelFilter(zeros(4,4,'uint8'),'Unknown'),'SmartPixel:InvalidFilter');
   t.verifyError(@()pixelQuality(x,x),'SmartPixel:InvalidImage');
  end
  function oversizedFilePreflight(t)
   folder=tempname;mkdir(folder);t.addTeardown(@()rmdir(folder,'s'));
   name=fullfile(folder,'large.png');
   % 2400^2 grayscale exceeds the conservative three-channel preflight limit.
   imwrite(zeros(2400,2400,'uint8'),name);
   t.verifyError(@()pixelLoadValidated(name),'SmartPixel:ImageTooLarge');
  end
  function appEmptyInputFallback(t)
   app=SmartPixelProcessorApp;
   t.addTeardown(@()delete(app));
   t.verifyEmpty(app.processImage(uint8([])));
   folder=tempname;mkdir(folder);t.addTeardown(@()rmdir(folder,'s'));
   x=uint8(reshape(0:255,16,16));
   name=fullfile(folder,'fixture.png');imwrite(x,name);app.loadImageFile(name);
   t.verifyEqual(app.processImage(),x);
   t.verifyEqual(app.processImage(uint8([])),x);
  end
 end
end
