function FruitGradingApp
    % Run this file to launch the frontend.

    % ---- 1. Create main window ----
    f=uifigure('Name','Fruit Quality Grading | DIP','Position',[100 100 1100 700]);
    g=uigridlayout(f,[4 3]);
    g.RowHeight={45,'1x','1x',125};
    g.ColumnWidth={'1x','1x','1x'};

    % ---- 2. Create toolbar and controls ----
    toolbar=uigridlayout(g,[1 5]);
    toolbar.Layout.Row=1;
    toolbar.Layout.Column=[1 3];
    toolbar.ColumnWidth={100,130,130,130,'1x'};
    uidrop=uidropdown(toolbar,'Items',{'Mango','Orange'});
    uibutton(toolbar,'Text','Upload image','ButtonPushedFcn',@loadImage);
    uibutton(toolbar,'Text','Analyze','ButtonPushedFcn',@runAnalysis);
    uibutton(toolbar,'Text','Export CSV','ButtonPushedFcn',@exportCSV);
    status=uilabel(toolbar,'Text','Upload one fruit image.');

    % ---- 3. Create six visualization panels ----
    a=gobjects(1,6);
    names={'Original','Fruit mask','Segmented fruit','Detected defects','Defect overlay','Quality scores'};
    for k=1:6
        a(k)=uiaxes(g);
        a(k).Layout.Row=2+floor((k-1)/3);
        a(k).Layout.Column=mod(k-1,3)+1;
        title(a(k),names{k});
    end

    % ---- 4. Create result display and initialize state ----
    out=uitextarea(g,'Editable','off','Value',{'Select fruit type, upload image, then Analyze.'});
    out.Layout.Row=4;
    out.Layout.Column=[1 3];
    I=[];
    r=[];
    filename='';
    uidrop.ValueChangedFcn=@resetResult;

    % ---- 5. Reset previous results ----
    function resetResult(~,~)
        r=[];
        status.Text='Analyze again after changing fruit type.';
        out.Value={'Previous result invalidated. Click Analyze.'};
        for j=2:6
            cla(a(j));
            title(a(j),names{j});
        end;
    end

    % ---- 6. Upload and display image ----
    function loadImage(~,~)
        [n,p]=uigetfile({'*.jpg;*.jpeg;*.png;*.bmp;*.tif','Images'});
        if isequal(n,0)
            return;
        end
        try
            [im,map]=imread(fullfile(p,n));
            if ~isempty(map)
                im=im2uint8(ind2rgb(im,map));
            end;
            I=im;
            filename=n;
            resetResult([],[]);
            imshow(I,'Parent',a(1));
            title(a(1),'Original');
            status.Text=n;
        catch e
            uialert(f,e.message,'Image error');
        end
    end

    % ---- 7. Run backend and display results ----
    function runAnalysis(~,~)
        if isempty(I)
            uialert(f,'Upload an image first.','Missing image');
            return;
        end
        r=[];
        try
            r=analyzeFruit(I,uidrop.Value);
            imgs={r.original,r.mask,r.segmented,r.defects,r.overlay};
            for j=1:5
                imshow(imgs{j},'Parent',a(j));
                title(a(j),names{j});
            end
            cla(a(6));
            bar(a(6),[r.surfaceScore r.colorScore r.shapeScore r.score]);
            a(6).XTick=1:4;
            a(6).XTickLabel={'Surface','Color','Shape','Overall'};
            ylim(a(6),[0 100]);
            title(a(6),'Quality scores');
            labels={'A: export candidate','B: lower visual quality','C: rejected by prototype'};
            label=labels{double(r.grade)-64};
            out.Value={sprintf('%s | Grade %s | Score %.1f/100',r.fruit,r.grade,r.score),label,sprintf('Visible defect estimate: %.2f%% | Color: %.1f | Shape: %.1f',r.defectPercent,r.colorScore,r.shapeScore),sprintf('Fruit area: %d pixels (not physical size).',r.areaPixels),'Academic visual estimate only; not certified export grading.'};
            if r.touchesBorder
                out.Value=[out.Value; {'Warning: fruit touches image border; retake photo.'}];
            end;
            status.Text='Analysis complete';
        catch e
            r=[];
            status.Text='Analysis failed';
            uialert(f,e.message,'Analysis error');
        end
    end

    % ---- 8. Export results to CSV ----
    function exportCSV(~,~)
        if isempty(r)
            uialert(f,'Analyze an image first.','No results');
            return;
        end
        [n,p]=uiputfile('*.csv','Save analysis','fruit_result.csv');
        if isequal(n,0)
            return;
        end
        T=table(string(filename),string(r.fruit),string(r.grade),r.score,r.defectPercent,r.colorScore,r.shapeScore,r.areaPixels,'VariableNames',{'Image','Fruit','Grade','Score','DefectPercent','ColorScore','ShapeScore','AreaPixels'});
        try
            writetable(T,fullfile(p,n));
            status.Text='CSV saved';
        catch e
            uialert(f,e.message,'Export error');
        end
    end
end
