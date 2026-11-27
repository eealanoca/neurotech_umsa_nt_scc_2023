function inventory = audit_network_layers()
%AUDIT_NETWORK_LAYERS Inspect stored EEG and policy layers using CPU inputs.
cfg = project_config();
inventory = table();
for family = ["eegnet","tcn"]
    stored = load(fullfile(cfg.root,'data','processed',family+"_mi.mat"),'net');
    net = stored.net;
    for i = 1:numel(net.Layers)-1
        layer = net.Layers(i);
        input = zeros(16,250,1,'single');
        output = activations(net,input,layer.Name,'OutputAs','channels','ExecutionEnvironment','cpu');
        shape = sprintf('%dx%dx%d',size(output,1),size(output,2),size(output,3));
        predecessor = "";
        if i>1, predecessor = string(net.Layers(i-1).Name); end
        inventory = [inventory; entry(family,"Classifier",layer,predecessor,shape)]; %#ok<AGROW>
    end
end
for family = ["td3","sac"]
    stored = load(fullfile(cfg.root,'data','processed',family+"_policy.mat"),'agent');
    actor = getActor(stored.agent);
    critics = getCritic(stored.agent);
    models = {getModel(actor),getModel(critics(1)),getModel(critics(2))};
    names = ["Actor","Critic 1","Critic 2"];
    for j = 1:numel(models)
        model = models{j};
        inputs = cell(1,numel(model.InputNames));
        for k = 1:numel(inputs)
            inputLayer = model.Layers(string({model.Layers.Name})==model.InputNames(k));
            inputs{k} = dlarray(zeros(inputLayer.InputSize,1,'single'),'CB');
        end
        edges = model.Connections;
        destination = extractBefore(string(edges.Destination)+"/","/");
        for i = 1:numel(model.Layers)
            layer = model.Layers(i);
            output = predict(model,inputs{:},'Outputs',layer.Name);
            predecessor = strjoin(string(edges.Source(destination==layer.Name))," + ");
            row = entry(family,names(j),layer,predecessor,string(size(output,1)));
            inventory = [inventory;row]; %#ok<AGROW>
        end
    end
end
writetable(inventory,fullfile(cfg.root,'results','network_layer_inventory.csv'));
end

function row = entry(family,component,layer,predecessor,shape)
count = 0;
for parameter = ["Weights","Bias","Offset","Scale"]
    if isprop(layer,parameter), count = count+numel(layer.(parameter)); end
end
identifier = string(layer.Name);
type = extractAfter(string(class(layer)),"nnet.cnn.layer.");
row = table(family,component,identifier,type,string(predecessor),string(shape),count, ...
    'VariableNames',{'Family','Component','Layer','Operator','Predecessors','OutputShape','Parameters'});
end
