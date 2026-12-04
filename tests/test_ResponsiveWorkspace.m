classdef test_ResponsiveWorkspace < matlab.unittest.TestCase
    methods (TestClassSetup)
        function addSourceFolder(testCase)
            folder = fileparts(mfilename('fullpath'));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(folder,'..','src')));
        end
    end

    methods (Test)
        function reflowsAtThreeWidthsWithoutReplacingControls(testCase)
            app = SmartPixelProcessorApp();
            testCase.addTeardown(@() delete(app));
            originals = app.OriginalImageAxes;
            processed = app.ProcessedImageAxes;
            analysis = app.HistogramAxes;
            originalCard = originals.Parent.Parent;
            processedCard = processed.Parent.Parent;
            analysisCard = analysis.Parent.Parent;
            figures = app.UIFigure;
            workspace = findall(figures,'Tag','SmartPixelWorkspace');
            testCase.assertNumElements(workspace,1);
            testCase.verifyTrue(strcmp(workspace.Scrollable,'on'));
            testCase.verifyEqual(figures.Color,[0.88 0.95 0.96],'AbsTol',1e-6);
            testCase.verifyEqual(app.ResetButton.BackgroundColor,[0.96 0.68 0.13],'AbsTol',1e-6);
            testCase.verifyEqual(app.ResetButton.Text,'Reset to Default');
            views = findall(figures,'Tag','SmartPixelPlots');
            actions = findall(figures,'Tag','SmartPixelActions');
            testCase.verifyEqual(app.FormulaLabel.Text,'Output = 1.000 * input +0.0');

            testCase.resizeTo(figures,1020,720);
            testCase.verifyEqual([originalCard.Layout.Row processedCard.Layout.Row analysisCard.Layout.Row],[1 1 1]);
            testCase.verifyEqual(originalCard.Layout.Column,[5 6]);
            testCase.verifyEqual(processedCard.Layout.Column,[3 4]);
            testCase.verifyEqual(analysisCard.Layout.Column,[1 2]);
            testCase.verifyEqual([views.Layout.Row actions.Layout.Row],[1 2]);
            testCase.verifyEqual(app.ContrastSlider.Layout.Row,1);
            testCase.verifyEqual(app.LoadButton.Layout.Column,2);
            testCase.verifyEqual(app.SaveButton.Layout.Column,3);
            testCase.verifyEqual(app.ResetButton.Layout.Column,4);

            testCase.resizeTo(figures,780,600);
            testCase.verifyEqual([originalCard.Layout.Row processedCard.Layout.Row analysisCard.Layout.Row],[1 1 2]);
            testCase.verifyEqual(originalCard.Layout.Column,[4 6]);
            testCase.verifyEqual(processedCard.Layout.Column,[1 3]);
            testCase.verifyEqual(analysisCard.Layout.Column,[1 6]);
            testCase.verifyEqual([views.Layout.Row actions.Layout.Row],[3 1]);
            testCase.verifyEqual(app.ContrastSlider.Layout.Row,1);

            testCase.resizeTo(figures,520,570);
            testCase.verifyEqual([originalCard.Layout.Row processedCard.Layout.Row analysisCard.Layout.Row],[1 2 3]);
            testCase.verifyEqual(processedCard.Layout.Column,[1 6]);
            testCase.verifyEqual(app.ContrastSlider.Layout.Row,2);
            testCase.verifyEqual(app.AnalysisDropDown.Layout.Row,7);
            testCase.verifyGreaterThan(sum([workspace.RowHeight{:}]),520);
            testCase.verifyGreaterThan(app.HistogramAxes.Position(4),100);
            testCase.verifyEqual(app.ResetButton.Layout.Column,3);
            testCase.resizeTo(figures,440,570);
            testCase.verifyEqual(app.ResetButton.Text,'Reset');

            testCase.resizeTo(figures,1020,720);
            testCase.verifyEqual([originalCard.Layout.Row processedCard.Layout.Row analysisCard.Layout.Row],[1 1 1]);
            testCase.verifyEqual(analysisCard.Layout.Column,[1 2]);
            testCase.verifyEqual([views.Layout.Row actions.Layout.Row],[1 2]);
            testCase.verifyEqual(app.ResetButton.Text,'Reset to Default');
            testCase.verifyEqual(app.ContrastSlider.Layout.Row,1);
            testCase.verifyTrue(originals == app.OriginalImageAxes);
            testCase.verifyTrue(processed == app.ProcessedImageAxes);
            testCase.verifyTrue(analysis == app.HistogramAxes);
        end

        function resizePreservesLoadedImageAndSettings(testCase)
            app = SmartPixelProcessorApp();
            testCase.addTeardown(@() delete(app));
            folder = tempname;
            mkdir(folder);
            testCase.addTeardown(@() rmdir(folder,'s'));
            filename = fullfile(folder,'input.png');
            output = fullfile(folder,'output.png');
            image = repmat(uint8(0:255),16,1);
            imwrite(image,filename);
            app.BrightnessSlider.Value = 20;
            app.ContrastSlider.Value = 25;
            app.AnalysisDropDown.Value = 'FFT';
            app.loadImageFile(filename);
            testCase.verifyEqual(app.FormulaLabel.Text,'Output = 1.500 * input +20.0');
            shown = findall(app.ProcessedImageAxes,'Type','image');
            testCase.assertNumElements(shown,1);
            testCase.verifyEqual(shown.CData(1,[1 65 129 193 256]),uint8([20 116 212 255 255]));
            testCase.verifyTrue(contains(app.HistogramAxes.Title.String,'FFT'));

            testCase.resizeTo(app.UIFigure,520,570);
            testCase.verifyTrue(isvalid(shown));
            testCase.verifyEqual(app.BrightnessSlider.Value,20);
            testCase.verifyEqual(app.ContrastSlider.Value,25);
            testCase.verifyEqual(app.AnalysisDropDown.Value,'FFT');
            app.saveImageFile(output);
            testCase.verifyEqual(imread(output),shown.CData);

            testCase.resizeTo(app.UIFigure,1020,720);
            app.resetControls();
            testCase.verifyEqual(app.AnalysisDropDown.Value,'Histogram');
            testCase.verifyEqual(app.BrightnessSlider.Value,0);
            testCase.verifyEqual(app.FormulaLabel.Text,'Output = 1.000 * input +0.0');
            testCase.verifyTrue(contains(app.HistogramAxes.Title.String,'Intensity Distribution'));
        end
    end

    methods (Access = private)
        function resizeTo(testCase,figureHandle,width,height)
            workspace = findall(figureHandle,'Tag','SmartPixelWorkspace');
            viewport = workspace.Parent;
            bounds = figureHandle.Position;
            figureHandle.Position = [bounds(1:2) width height];
            % The native window can deliver the resize callback later on Windows.
            % Wait for the actual viewport applied by the callback before reading
            % the controls; do not set their positions or call the callback here.
            deadline = tic;
            while toc(deadline) < 8
                drawnow;
                if all(abs(viewport.Position(3:4)-[width height]) <= 1)
                    return;
                end
                pause(0.05);
            end
            testCase.assertEqual(figureHandle.Position(3:4),[width height], ...
                'MATLAB did not accept the requested native window size.');
            testCase.assertEqual(viewport.Position(3:4),[width height], ...
                'The resize callback did not apply the new workspace size.');
        end
    end
end
