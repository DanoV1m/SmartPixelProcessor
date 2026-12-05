classdef test_SmartPixelProcessor < matlab.unittest.TestCase
    methods (TestClassSetup)
        function addSrcToPath(testCase)
            classPath = which(class(testCase));
            if ~isempty(classPath)
                addpath(fullfile(fileparts(classPath), '../src'));
            else
                addpath('src');
            end
        end
    end

    methods (Test)
        function testFileRoundTripAndAnalysis(testCase)
            app = SmartPixelProcessorApp;
            testCase.addTeardown(@() delete(app));
            folder = tempname; mkdir(folder);
            testCase.addTeardown(@() rmdir(folder, 's'));
            image = uint8(reshape(0:255, 16, 16));
            input = fullfile(folder, 'input.png'); output = fullfile(folder, 'output.png');
            imwrite(image, input);
            app.loadImageFile(input);
            app.saveImageFile(output);
            testCase.verifyEqual(imread(output), image);

            app.AnalysisDropDown.Value = 'FFT';
            app.loadImageFile(input);
            testCase.verifyTrue(contains(app.HistogramAxes.Title.String, 'FFT'));

            app.AnalysisDropDown.Value = 'Histogram';
            app.loadImageFile(input);
            testCase.verifyEqual(app.HistogramAxes.YDir, 'normal');

            app.resetControls();
            testCase.verifyEqual(app.AnalysisDropDown.Value, 'Histogram');
            testCase.verifyTrue(contains(app.QualityLabel.Text, 'SSIM'));
        end

        function testRGBALoadStripsAlpha(testCase)
            app = SmartPixelProcessorApp;
            testCase.addTeardown(@() delete(app));
            folder = tempname; mkdir(folder);
            testCase.addTeardown(@() rmdir(folder, 's'));
            rgb = uint8(cat(3, 100 * ones(8), 150 * ones(8), 200 * ones(8)));
            alpha = uint8(128 * ones(8));
            path = fullfile(folder, 'rgba.png');
            imwrite(rgb, path, 'Alpha', alpha);
            app.loadImageFile(path);
            out = app.processImage();
            testCase.verifyEqual(size(out), [8, 8, 3]);
        end

        function testGrayscaleConversion(testCase)
            app = SmartPixelProcessorApp;
            testCase.addTeardown(@() delete(app));
            image = uint8(cat(3, 255, 0, 0));
            app.GrayscaleSwitch.Value = 'On';
            result = app.processImage(image);
            expected = uint8(round(0.299 * 255));
            testCase.verifyEqual(result, expected);
        end

        function testLinearTransformClamping(testCase)
            app = SmartPixelProcessorApp;
            testCase.addTeardown(@() delete(app));
            img = uint8([0, 255]);
            app.ContrastSlider.Value = 50;
            app.BrightnessSlider.Value = 100;
            result = app.processImage(img);
            testCase.verifyEqual(result, uint8([100, 255]));
        end

        function testEdgeDetectionBinaryUint8(testCase)
            app = SmartPixelProcessorApp;
            testCase.addTeardown(@() delete(app));
            img = uint8(ones(10, 10) * 128);
            app.EdgeDetectionSwitch.Value = 'On';
            app.EdgeMethodDropDown.Value = 'Sobel';
            result = app.processImage(img);
            testCase.verifyClass(result, 'uint8');
            testCase.verifyTrue(all(ismember(unique(result), [0, 255])));
        end

        function testResetReturnsSlidersToZero(testCase)
            app = SmartPixelProcessorApp;
            testCase.addTeardown(@() delete(app));
            app.BrightnessSlider.Value = 50;
            app.ContrastSlider.Value = -25;
            app.GrayscaleSwitch.Value = 'On';
            app.EdgeDetectionSwitch.Value = 'On';
            app.FilterDropDown.Value = 'Gaussian';
            app.resetControls();
            testCase.verifyEqual(app.BrightnessSlider.Value, 0);
            testCase.verifyEqual(app.ContrastSlider.Value, 0);
            testCase.verifyEqual(app.GrayscaleSwitch.Value, 'Off');
            testCase.verifyEqual(app.EdgeDetectionSwitch.Value, 'Off');
            testCase.verifyEqual(app.FilterDropDown.Value, 'None');
        end
    end
end
