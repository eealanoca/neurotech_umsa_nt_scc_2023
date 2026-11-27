function [pairs,affected] = duplicate_trials(manifest,sketch,root,cfg)
%DUPLICATE_TRIALS Verify between-subject repeats before partitioning EEG.
n = height(manifest);
affected = false(n,1);
subject = manifest.subject;
exact = strcmp(manifest.status,"annotations")==0 & subject>0 & manifest.sha256~="";
[hashGroup,~] = findgroups(manifest.sha256);
hashSizes = accumarray(hashGroup(exact),1);
matches = zeros(0,3);
for group = find(hashSizes>1)'
    rows = find(exact & hashGroup==group);
    candidates = nchoosek(rows,2);
    candidates = candidates(subject(candidates(:,1))~=subject(candidates(:,2)),:);
    matches = [matches;candidates ones(size(candidates,1),1)]; %#ok<AGROW>
end
for offset = 1:96:n
    rows = offset:min(offset+95,n);
    similarity = sketch(rows,:)*sketch';
    for j = 1:numel(rows)
        i = rows(j);
        candidates = find(similarity(j,:)' >= 0.995 & subject~=subject(i) & ...
            subject>0 & subject(i)>0 & (1:n)'>i & hashGroup~=hashGroup(i));
        if isempty(candidates)
            continue
        end
        a = read_milimb_trial(fullfile(root,manifest.relativePath(i)),cfg);
        a = a-mean(a,1);
        a = a./max(vecnorm(a,2,1),1e-10);
        for other = candidates'
            b = read_milimb_trial(fullfile(root,manifest.relativePath(other)),cfg);
            b = b-mean(b,1);
            b = b./max(vecnorm(b,2,1),1e-10);
            correlation = median(sum(a.*b,1));
            if correlation>=0.9995
                matches(end+1,:) = [i other correlation]; %#ok<AGROW>
            end
        end
    end
end
matches = sortrows(matches,[1 2]);
left = matches(:,1);
right = matches(:,2);
affected([left;right]) = true;
pairs = table(manifest.relativePath(left),manifest.relativePath(right), ...
    subject(left),subject(right),matches(:,3),hashGroup(left)==hashGroup(right), ...
    'VariableNames',{'PathA','PathB','SubjectA','SubjectB','MedianCorrelation','ExactFile'});
end
