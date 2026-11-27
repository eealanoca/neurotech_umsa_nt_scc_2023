function layers = eeg_layers(kind,channels,samples,classCount)
%EEG_LAYERS Compact image-shaped EEGNet and dilated temporal CNN.
input = imageInputLayer([channels samples 1],'Normalization','none','Name','eeg');
switch string(kind)
    case "EEGNet"
        core = [
            convolution2dLayer([1 32],8,'Padding','same','Name','temporal')
            batchNormalizationLayer('Name','bn_temporal')
            groupedConvolution2dLayer([channels 1],2,8,'Name','spatial')
            batchNormalizationLayer('Name','bn_spatial')
            eluLayer('Name','elu_spatial')
            averagePooling2dLayer([1 4],'Stride',[1 4],'Name','pool_spatial')
            dropoutLayer(0.30,'Name','drop_spatial')
            groupedConvolution2dLayer([1 16],1,16,'Padding','same','Name','depthwise')
            convolution2dLayer(1,16,'Name','pointwise')
            batchNormalizationLayer('Name','bn_separable')
            eluLayer('Name','elu_separable')
            averagePooling2dLayer([1 8],'Stride',[1 8],'Name','pool_separable')
            dropoutLayer(0.30,'Name','drop_separable')];
    case "TCN"
        core = [
            convolution2dLayer([channels 1],12,'Name','spatial')
            batchNormalizationLayer('Name','bn_spatial')
            reluLayer('Name','relu_spatial')
            convolution2dLayer([1 9],12,'Padding','same','DilationFactor',[1 1],'Name','time_1')
            batchNormalizationLayer('Name','bn_1')
            reluLayer('Name','relu_1')
            convolution2dLayer([1 9],12,'Padding','same','DilationFactor',[1 4],'Name','time_4')
            batchNormalizationLayer('Name','bn_4')
            reluLayer('Name','relu_4')
            convolution2dLayer([1 9],12,'Padding','same','DilationFactor',[1 8],'Name','time_8')
            reluLayer('Name','relu_8')
            globalAveragePooling2dLayer('Name','global_mean')
            dropoutLayer(0.25,'Name','drop')];
    otherwise
        error('Unsupported EEG architecture %s.',kind);
end
layers = [input;core;fullyConnectedLayer(classCount,'Name','linear'); ...
    softmaxLayer('Name','probability');classificationLayer('Name','class')];
end
