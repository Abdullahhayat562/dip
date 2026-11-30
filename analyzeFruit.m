function r = analyzeFruit(I,fruit)
    % Classical DIP analysis for one fruit on a contrasting background.

    % ---- 1. Image preprocessing ----
    if size(I,3)==1
        I=repmat(I,1,1,3);
    end
    I=im2uint8(I(:,:,1:3));
    I=imresize(I,[NaN min(800,size(I,2))]);

    % ---- 2. Convert RGB to Lab and HSV ----
    J=im2double(I);
    L=rgb2lab(J);
    H=rgb2hsv(J);
    S=H(:,:,2);
    V=H(:,:,3);
    hue=H(:,:,1);

    % ---- 3. Segment fruit using background color distance ----
    % Estimate background from image border in Lab color space.
    [h,w,~]=size(J);
    b=max(1,round(min(h,w)*.04));
    border=false(h,w);
    border([1:b,end-b+1:end],:)=true;
    border(:,[1:b,end-b+1:end])=true;
    D=zeros(h,w);
    for k=1:3
        a=L(:,:,k);
        D=D+(a-median(a(border))).^2;
    end;
    D=sqrt(D);
    N=mat2gray(D);
    M=N>max(.10,graythresh(N)*.75);
    M=imclose(M,strel('disk',max(2,round(min(h,w)*.015)),0));
    M=imfill(M,'holes');
    M=bwareaopen(M,max(10,round(h*w*.005)));
    M=bwareafilt(M,1);
    if nnz(M)<.03*h*w || nnz(M)>.95*h*w
        error('Segmentation failed. Use one fruit on a plain contrasting background.');
    end

    % ---- 4. Extract geometric features ----
    p=regionprops(M,'Area','Perimeter','Solidity','BoundingBox');

    % ---- 5. Remove boundary pixels from defect analysis ----
    % Exclude silhouette edge to reduce false defect detections.
    inner=imerode(M,strel('disk',max(2,round(min(h,w)*.012)),0));
    if ~any(inner(:))
        inner=M;
    end

    % ---- 6. Detect visible surface defects ----
    % Dark brown/black areas relative to the fruit's own brightness.
    med=median(V(inner));
    dark=V<max(.12,.53*med);
    brown=(hue<.13 | hue>.95) & S>.20 & V<.72*med;
    def=(dark|brown)&inner;
    def=bwareaopen(def,max(5,round(nnz(M)*.0005)));
    defect=100*nnz(def)/nnz(inner);

    % ---- 7. Evaluate fruit color ----
    if strcmpi(fruit,'Orange')
        good=hue>=.035 & hue<=.18 & S>.25 & V>.25;
    else
        good=(hue<=.19 | hue>=.94 | (hue>.19 & hue<.42)) & S>.20 & V>.25;
    end
    color=100*nnz(good&inner)/nnz(inner);

    % ---- 8. Evaluate fruit shape ----
    circularity=min(1,4*pi*p.Area/max(p.Perimeter^2,eps));
    shape=100*(.7*p.Solidity+.3*circularity);
    if strcmpi(fruit,'Mango')
        shape=100*(.85*p.Solidity+.15*circularity);
    end

    % ---- 9. Calculate weighted quality score ----
    surface=max(0,100-5*defect);
    score=.55*surface+.25*color+.20*shape;

    % ---- 10. Assign quality grade ----
    if score>=80 && defect<=4
        grade='A';
    elseif score>=60 && defect<=12
        grade='B';
    else
        grade='C';
    end

    % ---- 11. Prepare visualization images ----
    seg=I;
    for k=1:3
        a=seg(:,:,k);
        a(~M)=0;
        seg(:,:,k)=a;
    end
    ov=I;
    for k=1:3
        a=ov(:,:,k);
        if k==1
            a(def)=255;
        else
            a(def)=0;
        end;
        ov(:,:,k)=a;
    end

    % ---- 12. Return analysis results ----
    r=struct('original',I, ...
        'mask',M, ...
        'segmented',seg, ...
        'defects',def, ...
        'overlay',ov, ...
        'fruit',fruit, ...
        'score',score, ...
        'grade',grade, ...
        'defectPercent',defect, ...
        'colorScore',color, ...
        'shapeScore',shape, ...
        'surfaceScore',surface, ...
        'areaPixels',p.Area, ...
        'boundingBox',p.BoundingBox, ...
        'touchesBorder',any(M(1,:))||any(M(end,:))||any(M(:,1))||any(M(:,end)));
end
