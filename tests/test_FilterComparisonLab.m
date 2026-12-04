classdef test_FilterComparisonLab < matlab.unittest.TestCase
    methods (TestClassSetup)
        function useSource(testCase)
            folder = fileparts(mfilename('fullpath'));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(folder,'..','src')));
        end
    end

    methods (Test)
        function sameNoiseDrivesBothRealFilters(testCase)
            reference = repmat(uint8(round(linspace(30,210,128))),96,1);
            for mode = {'gaussian','impulse'}
                r = pixelFilterStudy(reference,mode{1},12,71);
                again = pixelFilterStudy(reference,mode{1},12,71);
                testCase.verifyEqual(r,again);
                different = pixelFilterStudy(reference,mode{1},12,72);
                testCase.verifyNotEqual(r.noisy,different.noisy);
                testCase.verifyEqual(r.gaussian,pixelFilter(r.noisy,'Gaussian'));
                testCase.verifyEqual(r.median,pixelFilter(r.noisy,'Median'));
                [p,s] = pixelQuality(reference,r.gaussian);
                testCase.verifyEqual(r.metrics(2,:),[p,s],'AbsTol',1e-12);
                [p,s] = pixelQuality(reference,r.median);
                testCase.verifyEqual(r.metrics(3,:),[p,s],'AbsTol',1e-12);
            end
        end

        function zeroNoiseAndRgbPixelMasks(testCase)
            reference = repmat(reshape(uint8([90 120 150]),1,1,3),96,128);
            before = rng;
            z = pixelFilterStudy(reference,'gaussian',0,71);
            testCase.verifyEqual(z.noisy,reference);
            testCase.verifyEqual(z.metrics(1,:),[Inf 1],'AbsTol',1e-12);
            s = pixelFilterStudy(reference,'impulse',12,71);
            testCase.verifyEqual(rng,before);
            masks = s.noisy~=reference;
            testCase.verifyEqual(masks(:,:,1),masks(:,:,2));
            testCase.verifyEqual(masks(:,:,1),masks(:,:,3));
            testCase.verifySize(s.gaussian,size(reference));
            testCase.verifySize(s.median,size(reference));
            testCase.verifyGreaterThan(s.metrics(3,1),s.metrics(2,1));
        end

        function rejectedInputsAreClear(testCase)
            testCase.verifyError(@() pixelFilterStudy(uint8(zeros(8,32)),'impulse',10,71), ...
                'SmartPixel:ReferenceTooSmall');
            testCase.verifyError(@() pixelFilterStudy(uint8(zeros(24,32,4)),'gaussian',10,71), ...
                'SmartPixel:InvalidReference');
        end

        function appRerendersAllFourImagesAndMetrics(testCase)
            lab = SmartPixelFilterLab();
            testCase.addTeardown(@() delete(lab));
            oldTable = findall(lab,'Tag','FilterStudyMetrics');
            labels = {'Noisy baseline';'Gaussian';'Median'};
            testCase.verifyEqual(oldTable.Data(:,1),labels);
            oldScore = oldTable.Data;
            layout = findall(lab,'Tag','FilterStudyWorkspace');
            viewport = layout.Parent;
            cleanAxes = findall(lab,'Tag','FilterStudyAxes1');
            noisyAxes = findall(lab,'Tag','FilterStudyAxes2');
            clean = findall(cleanAxes,'Type','image');
            noisyBefore = findall(noisyAxes,'Type','image');
            original = clean.CData;
            originalNoise = noisyBefore.CData;

            control = findall(lab,'Tag','FilterStudyNoise');
            control.Value = 'gaussian';
            feval(control.ValueChangedFcn,control,struct('Value','gaussian'));
            rerenderedClean = findall(cleanAxes,'Type','image');
            testCase.verifyEqual(rerenderedClean.CData,original);
            expected = pixelFilterStudy(original,'gaussian',20,71);
            pixels = findall(noisyAxes,'Type','image');
            testCase.verifyEqual(pixels.CData,expected.noisy);
            testCase.verifyNotEqual(pixels.CData,originalNoise);
            testCase.verifyNotEqual(oldTable.Data,oldScore);
            for k = 3:4
                panelAxes = findall(lab,'Tag',sprintf('FilterStudyAxes%d',k));
                testCase.assertNumElements(findall(panelAxes,'Type','image'),1);
            end

            bounds = lab.Position;
            lab.Position = [bounds(1:2) 510 650];
            started = tic;
            while toc(started)<8 && any(abs(viewport.Position(3:4)-[510 650])>1)
                drawnow; pause(.05);
            end
            drawnow;
            testCase.assertEqual(viewport.Position(3:4),[510 650],'AbsTol',1);
            card = findall(lab,'Tag','FilterStudyCard4');
            testCase.verifyEqual(card.Layout.Row,4);
            testCase.verifyTrue(strcmp(layout.Scrollable,'on'));
        end
    end
end
