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

        function uploadedReferenceOptimization(t)
            folder=t.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            [x,y]=meshgrid(1:96);
            truth=false(96);
            truth(20:23,26:29)=true;
            truth(62:65,70:73)=true;
            image=uint8(25+x+90*truth+12*sin(x*2).*cos(y));
            imwrite(image,fullfile(folder,'scene.png'));
            imwrite(truth,fullfile(folder,'mask.png'));
            imwrite(uint8(truth*17),fullfile(folder,'invalid.png'));
            imwrite(false(24),fullfile(folder,'size.png'));

            selections={'scene.png','mask.png',0,'invalid.png','size.png',0,'scene.png'};
            fig=pixelOptimizationDemo(@pick);
            t.addTeardown(@()delete(fig));
            report=findobj(fig,'Tag','OptimizationReport');
            status=findobj(fig,'Tag','OptimizationStatus');
            clearButton=findobj(fig,'Tag','OptimizationClear');
            click(fig,'OptimizationLoad');
            click(fig,'OptimizationRun');
            t.verifyTrue(all(isnan(report.Data.IoU)));
            click(fig,'OptimizationReference');
            t.verifyEmpty(report.Data);
            click(fig,'OptimizationRun');
            result=report.Data;
            t.verifyEqual(result.Sensitivity(result.Selected),.35);
            t.verifyEqual(result.IoU(result.Selected),1);
            t.verifyLessThan(result.IoU(result.Method=="Global Otsu"),.05);
            t.verifyEqual(result.Count(result.Selected),2);
            output=findobj(findobj(fig,'Tag','OptimizationMask'),'Type','image');
            t.verifyEqual(logical(output.CData),truth);
            click(fig,'OptimizationReference'); % cancel
            t.verifyEqual(report.Data,result);
            click(fig,'OptimizationReference'); % invalid labels
            t.verifyTrue(contains(status.Text,'foreground'));
            click(fig,'OptimizationReference'); % wrong dimensions
            t.verifyTrue(contains(status.Text,'dimensions'));
            click(fig,'OptimizationLoad'); % cancel
            t.verifyEqual(report.Data,result);
            click(fig,'OptimizationRun');
            t.verifyEqual(report.Data.IoU,result.IoU);
            click(fig,'OptimizationClear');
            t.verifyEmpty(report.Data);
            t.verifyEqual(string(clearButton.Enable),"off");
            click(fig,'OptimizationRun');
            t.verifyTrue(all(isnan(report.Data.IoU)));
            click(fig,'OptimizationLoad');
            t.verifyEmpty(report.Data);

            function [file,path]=pick(~)
                file=selections{1};
                selections(1)=[];
                path=folder;
            end
        end
        function optInWindow(t)
            app=SmartPixelProcessorApp;
            t.addTeardown(@()delete(app));
            click(app.UIFigure,'OptimizationButton');
            fig=findall(groot,'Tag','OptimizationFigure');
            t.assertNumElements(fig,1);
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

function click(fig,tag)
    button=findobj(fig,'Tag',tag);
    callback=button.ButtonPushedFcn;
    callback(button,[]);
end
