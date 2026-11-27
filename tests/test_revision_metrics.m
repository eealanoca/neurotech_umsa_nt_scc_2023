function test_revision_metrics()
%TEST_REVISION_METRICS Validate perfect and missing-prediction metric cases.
labels = ["CLH","CRH","rest"];
truth = [1;2;3;1;2;3];
ids = [1;1;1;2;2;2];
probabilities = 0.01*ones(6,3);
for i = 1:numel(truth)
    probabilities(i,truth(i)) = 0.98;
end
allRest = repmat([0.01 0.01 0.98],6,1);
[metrics,perClass,~,coverage,confusion] = holdout_score_metrics( ...
    ["perfect","allRest"],{probabilities,allRest},truth,ids,labels);
assert(abs(metrics.PooledAccuracy(1)-1)<eps);
assert(abs(metrics.MacroAUROC(1)-1)<eps && abs(metrics.MacroAveragePrecision(1)-1)<eps);
assert(all(confusion{1}==2*eye(3),'all'));
assert(abs(metrics.SubjectBalancedAccuracy(2)-1/3)<eps);
assert(all(perClass.Precision(perClass.Predicted==0)==0));
assert(all(coverage.Coverage==1));

covariances = cat(4,[2 0.4;0.4 1],[1 0.2;0.2 3],eye(2),[100 0;0 1]);
reference = covariance_tangent(covariances(:,:,:,1:3),[true true false]);
withExtraTest = covariance_tangent(covariances,[true true false false]);
assert(all(isfinite(withExtraTest),'all'));
assert(max(abs(reference-withExtraTest(1:3,:)),[],'all')<1e-12);

[B,limits] = joint_projection();
[~,u,q] = assembly_motion_profile();
assert(max(abs(q-u*B'),[],'all')==0);
assert(all(u>=limits(:,1)' & u<=limits(:,2)','all'));
end
