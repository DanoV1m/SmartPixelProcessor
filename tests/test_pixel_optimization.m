classdef test_pixel_optimization < matlab.unittest.TestCase
    methods(TestClassSetup)
        function paths(~)
            addpath(fullfile(fileparts(mfilename('fullpath')),'..','src'));
        end
    end
    methods(Test)
        function twoRegionOracle(t)
            truth=false(24,30);
            truth(4:7,3:8)=true;
            truth(12:16,18:21)=true;
            image=uint8(10+220*truth);
            [mask,regions,report]=pixelOptimize(cat(3,image,image,image),Reference=truth);
            t.verifyEqual(mask,truth);
            t.verifyEqual(sort([regions.Area]),[20 24]);
            t.verifyEqual(report.IoU(report.Selected),1);
            t.verifyEqual(report.IoU(report.Selected),max(report.IoU));
            t.verifyEqual(sum(report.Selected),1);
            t.verifyTrue(all(isfinite(report.Median_ms)&report.Median_ms>=0));
            disp(report);
        end

        function connectivityAndFiltering(t)
            truth=false(12);
            truth(3,3)=true;
            truth(4,4)=true;
            image=uint8(200*truth);
            [mask4,regions4]=pixelOptimize(image,Reference=truth,MinArea=2,Connectivity=4);
            [mask8,regions8]=pixelOptimize(image,Reference=truth,MinArea=2,Connectivity=8);
            t.verifyFalse(any(mask4(:)));
            t.verifyEmpty(regions4);
            t.verifyEqual(mask8,truth);
            t.verifyEqual([regions8.Area],2);
        end

        function featureChoiceAndValidation(t)
            ramp=repmat(uint8(linspace(0,255,96)),64,1);
            [~,~,report,features]=pixelOptimize(ramp);
            t.verifyTrue(features.PreferAdaptive);
            t.verifyEqual(report.Method(report.Selected),"Adaptive");
            t.verifyTrue(all(isnan(report.IoU)));
            [mask,regions,report]=pixelOptimize(uint8(ones(10)),Reference=false(10));
            t.verifyFalse(any(mask(:)));
            t.verifyEmpty(regions);
            t.verifyEqual(report.IoU,ones(4,1));
            t.verifyError(@()pixelOptimize(uint8(ones(8))),'SmartPixel:OptimizationSize');
            t.verifyError(@()pixelOptimize(ramp,Reference=false(9)),'SmartPixel:OptimizationReference');
        end

        function optInWindow(t)
            app=SmartPixelProcessorApp;
            t.addTeardown(@()delete(app));
            t.verifyNotEmpty(findobj(app.UIFigure,'Tag','OptimizationButton'));
            fig=pixelOptimizationDemo();
            t.addTeardown(@()delete(fig));
            button=findobj(fig,'Tag','OptimizationRun');
            callback=button.ButtonPushedFcn;
            callback(button,[]);
            tableControl=findobj(fig,'Tag','OptimizationReport');
            t.verifyEqual(height(tableControl.Data),4);
            t.verifyNotEmpty(findobj(findobj(fig,'Tag','OptimizationMask'),'Type','image'));
        end
    end
end
