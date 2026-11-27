function [scores,model] = shrink_lda(x,y,test,classes,shrinkage)
%SHRINK_LDA Equal priors and class-balanced pooled covariance.
if nargin < 5, shrinkage = 0.20; end
assert(isscalar(shrinkage) && isfinite(shrinkage) && shrinkage>=0 && shrinkage<=1);
p = size(x,2);
model.center = mean(x,1);
model.scale = max(std(x,0,1),1e-8);
x = (x-model.center)./model.scale;
test = (test-model.center)./model.scale;
means = zeros(p,numel(classes));
covariance = zeros(p,p);
for i = 1:numel(classes)
    values = x(y==classes(i),:);
    assert(size(values,1)>=2);
    means(:,i) = mean(values,1)';
    covariance = covariance+cov(values)/numel(classes);
end
covariance = (1-shrinkage)*covariance+(shrinkage*trace(covariance)/p+1e-6)*eye(p);
model.weights = covariance\means;
model.bias = -0.5*sum(means.*model.weights,1);
scores = test*model.weights+model.bias;
end
