function [metrics,perClass,reliability,coverage,matrices,subjectRows] = ...
    holdout_score_metrics(methods,posterior,truth,subjects,labels)
%HOLDOUT_SCORE_METRICS Pooled classification, confidence and subject metrics.
n = numel(truth);
onehot = full(sparse((1:n)',truth,1,n,numel(labels)));
metrics = table();
perClass = table();
reliability = table();
coverage = table();
subjectRows = table();
matrices = cell(size(methods));
edges = 0:0.1:1;
for i = 1:numel(methods)
    method = methods(i);
    p = posterior{i};
    assert(isequal(size(p),size(onehot)) && all(isfinite(p),'all') && ...
        all(p>=0,'all') && all(abs(sum(p,2)-1)<1e-5));
    [confidence,predicted] = max(p,[],2);
    correct = predicted==truth;
    C = accumarray([truth predicted],1,[numel(labels) numel(labels)]);
    matrices{i} = C;
    support = sum(C,2);
    predictedCount = sum(C,1)';
    tp = diag(C);
    recall = tp./support;
    precision = tp./max(predictedCount,1);
    f1 = 2*tp./(support+predictedCount);
    auroc = zeros(numel(labels),1);
    ap = auroc;
    for c = 1:numel(labels)
        [auroc(c),ap(c)] = rankingMetrics(p(:,c),truth==c);
    end
    perClass = [perClass;table(repmat(method,numel(labels),1),labels(:),support,predictedCount, ...
        precision,recall,f1,auroc,ap,'VariableNames', ...
        {'Method','Class','Support','Predicted','Precision','Recall','F1','AUROC','AveragePrecision'})]; %#ok<AGROW>
    ece = 0;
    for b = 1:numel(edges)-1
        in = confidence>=edges(b) & (confidence<edges(b+1) | (b==numel(edges)-1 & confidence<=1));
        k = nnz(in);
        if k==0, continue; end
        fit = mean(confidence(in));
        actual = mean(correct(in));
        ece = ece + k/n*abs(fit-actual);
        reliability = [reliability;table(method,edges(b),edges(b+1),k,fit,actual, ...
            'VariableNames',{'Method','Lower','Upper','Trials','Confidence','Accuracy'})]; %#ok<AGROW>
    end
    for cutoff = (0.30:0.025:0.95)
        accept = confidence>=cutoff;
        risk = NaN;
        if any(accept), risk = mean(~correct(accept)); end
        coverage = [coverage;table(method,cutoff,mean(accept),risk,nnz(accept), ...
            'VariableNames',{'Method','Threshold','Coverage','ErrorAmongAccepted','Accepted'})]; %#ok<AGROW>
    end
    theseSubjects = unique(subjects);
    subjectBA = nan(numel(theseSubjects),1);
    for j = 1:numel(theseSubjects)
        rows = subjects==theseSubjects(j);
        counts = accumarray([truth(rows) predicted(rows)],1,size(C));
        supportSubject = sum(counts,2);
        if all(supportSubject>0)
            subjectBA(j) = mean(diag(counts)./supportSubject);
        end
    end
    subjectRows = [subjectRows;table(repmat(method,numel(theseSubjects),1),theseSubjects,subjectBA, ...
        'VariableNames',{'Method','Subject','BalancedAccuracy'})]; %#ok<AGROW>
    observed = sum(tp)/n;
    prior = dot(support,predictedCount)/n^2;
    kappa = (observed-prior)/(1-prior);
    brier = mean(sum((p-onehot).^2,2));
    logloss = -mean(log(max(sum(p.*onehot,2),1e-12)));
    metrics = [metrics;table(method,n,nnz(isfinite(subjectBA)),observed,mean(recall), ...
        mean(subjectBA,'omitnan'),mean(f1),kappa,mean(auroc),mean(ap),logloss,brier,ece, ...
        'VariableNames',{'Method','Trials','Subjects','PooledAccuracy','PooledBalancedAccuracy', ...
        'SubjectBalancedAccuracy','MacroF1','Kappa','MacroAUROC','MacroAveragePrecision', ...
        'LogLoss','Brier','ECE'})]; %#ok<AGROW>
end
end

function [auc,averagePrecision] = rankingMetrics(score,positive)
[s,index] = sort(score,'descend');
positive = positive(index);
endpoints = find([diff(s)~=0;true]);
tp = cumsum(positive);
tp = tp(endpoints);
fp = endpoints-tp;
recall = [0;tp/nnz(positive)];
falsePositiveRate = [0;fp/nnz(~positive)];
precision = tp./endpoints;
auc = trapz(falsePositiveRate,recall);
averagePrecision = sum(diff(recall).*precision);
end
