function splits = eeg_splits(trials,protocol,classes,seed)
%EEG_SPLITS Construct immutable trial-level splits ahead of feature extraction.
subjects = unique(trials.subject);
stream = RandStream('mt19937ar','Seed',seed);
splits = struct('train',{},'test',{},'id',{});
switch string(protocol)
    case "loso"
        for subject = subjects'
            test = trials.subject==subject;
            splits(end+1) = split(~test,test,subject); %#ok<AGROW>
        end
    case "inter"
        assignment = mod(randperm(stream,numel(subjects))-1,min(5,numel(subjects)))+1;
        for i = unique(assignment)
            test = ismember(trials.subject,subjects(assignment==i));
            splits(end+1) = split(~test,test,i); %#ok<AGROW>
        end
    case "intra"
        for subject = subjects'
            rows = find(trials.subject==subject);
            test = false(height(trials),1);
            for class = classes
                candidates = rows(trials.label(rows)==class);
                if numel(candidates)>=2
                    n = max(1,round(0.25*numel(candidates)));
                    test(candidates(randperm(stream,numel(candidates),n))) = true;
                end
            end
            train = trials.subject==subject & ~test;
            splits(end+1) = split(train,test,subject); %#ok<AGROW>
        end
    otherwise
        error('Unknown evaluation protocol %s.',protocol);
end
end

function value = split(train,test,id)
assert(~any(train & test));
value = struct('train',train,'test',test,'id',id);
end
