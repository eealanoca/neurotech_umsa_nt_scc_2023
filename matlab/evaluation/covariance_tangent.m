function features = covariance_tangent(covariance,fit)
%COVARIANCE_TANGENT Trace regularization and training-only log-Euclidean anchor.
channels = size(covariance,1);
bands = size(covariance,3);
trials = size(covariance,4);
assert(numel(fit)==trials && any(fit));
upper = triu(true(channels),1);
featuresPerBand = channels*(channels+1)/2;
features = zeros(trials,bands*featuresPerBand);
for b = 1:bands
    regularized = zeros(channels,channels,trials);
    anchorLog = zeros(channels);
    for i = 1:trials
        A = double(covariance(:,:,b,i));
        A = 0.84*A/max(trace(A),eps)+0.16*eye(channels)/channels;
        regularized(:,:,i) = A;
        if fit(i)
            anchorLog = anchorLog+spdLog(A);
        end
    end
    anchorInverseSqrt = expm(-anchorLog/(2*nnz(fit)));
    columns = (b-1)*featuresPerBand+(1:featuresPerBand);
    for i = 1:trials
        T = spdLog(anchorInverseSqrt*regularized(:,:,i)*anchorInverseSqrt);
        features(i,columns) = [diag(T);sqrt(2)*T(upper)]';
    end
end
end

function y = spdLog(x)
[V,d] = eig((x+x')/2,'vector');
y = (V.*log(max(d,1e-10))')*V';
end
