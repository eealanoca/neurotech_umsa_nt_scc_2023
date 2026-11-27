function p = predict_milimb_waveform(raw,model)
%PREDICT_MILIMB_WAVEFORM Trial-end probabilities [left, right, rest] on the project montage.
if nargin<2
    cfg = project_config();
    stored = load(fullfile(cfg.root,'data','processed','milimb_waveform_lda.mat'),'model');
    model = stored.model;
end
[~,x] = milimb_waveform_traces(raw);
s = ((x-model.center)./model.scale)*model.weights+model.bias;
p = exp((s-max(s))/model.logitScale);
p = p/sum(p);
end
