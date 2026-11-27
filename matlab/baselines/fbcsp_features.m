function x = fbcsp_features(C,train,labels,classes)
%FBCSP_FEATURES Learn two extreme filters per side for each one-vs-rest task.
c = size(C,1);
n = size(C,4);
bands = size(C,3);
x = zeros(n,4*numel(classes)*bands);
offset = 0;
for b = 1:bands
    flat = double(reshape(C(:,:,b,:),c*c,n));
    power = max(sum(flat(1:c+1:end,:),1),1e-12);
    normalized = flat./power;
    classCovariance = zeros(c,c,numel(classes));
    for i = 1:numel(classes)
        indices = train & labels==classes(i);
        classCovariance(:,:,i) = reshape(mean(normalized(:,indices),2),c,c);
    end
    for i = 1:numel(classes)
        positive = classCovariance(:,:,i);
        negative = mean(classCovariance(:,:,setdiff(1:numel(classes),i)),3);
        [V,D] = eig(positive,positive+negative+1e-5*eye(c),'vector');
        [~,order] = sort(D);
        filters = V(:,order([1 2 end-1 end]));
        weights = reshape(reshape(filters,c,1,4).*reshape(filters,1,c,4),c*c,4);
        x(:,offset+(1:4)) = log(max(normalized'*weights,1e-12));
        offset = offset+4;
    end
end
end
