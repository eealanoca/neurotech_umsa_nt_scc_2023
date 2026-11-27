function result = acquire_eeg(mode,source,callback)
%ACQUIRE_EEG Stream simulation, an offline trial, or a BrainFlow bench capture.
% Callback receives only complete windows and is optional. No actuator output.
cfg = project_config();
if nargin < 3, callback = @(~) []; end
samples = 2*cfg.fs;
hop = round(cfg.hopSeconds*cfg.fs);
ring = zeros(samples,numel(cfg.channels));
times = zeros(samples,1);
clean = 0;
count = 0;
lastTimestamp = -Inf;
losses = 0;
windows = 0;
previousPacket = [];
mode = string(mode);
switch mode
    case "simulation"
        t = (0:cfg.trialRows-1)'/cfg.fs;
        push(8*sin(2*pi*10*t+(0:15)*0.18)+4*cos(2*pi*21*t),t,[]);
    case "replay"
        x = read_milimb_trial(source,cfg);
        push(x,(0:size(x,1)-1)'/cfg.fs,[]);
    case "live"
        assert(isfield(source,'electrodes') && isequal(string(source.electrodes(:))',cfg.channels), ...
            'Provide a verified electrode-to-board slot mapping.');
        assert(isfield(source,'port') && strlength(string(source.port))>0 ...
            && isfield(source,'seconds') && isfinite(source.seconds) && source.seconds>0);
        assert(isfield(source,'packetStep') && ismember(source.packetStep,[1 2]), ...
            'Measure the packet sequence step for the board and firmware.');
        assert(exist('BoardShim','class')==8,'Install the BrainFlow MATLAB binding.');
        id = int32(2);
        parameters = BrainFlowInputParams();
        parameters.serial_port = char(source.port);
        board = BoardShim(id,parameters);
        board.prepare_session();
        session = onCleanup(@() releaseBoard(board));
        assert(BoardShim.get_sampling_rate(id)==cfg.fs,'Unexpected hardware sampling rate.');
        eeg = BoardShim.get_eeg_channels(id);
        timestamps = BoardShim.get_timestamp_channel(id);
        packets = BoardShim.get_package_num_channel(id);
        assert(numel(eeg)==numel(cfg.channels));
        board.start_stream(1024,'');
        clock = tic;
        while toc(clock)<source.seconds
            data = board.get_board_data();
            if ~isempty(data)
                push(data(eeg,:)',data(timestamps,:)',data(packets,:)');
            end
            pause(0.04);
        end
    otherwise
        error('Choose simulation, replay or live.');
end
result = struct('mode',mode,'samples',count,'discontinuities',losses,'completedWindows',windows);

    function push(x,stamp,packets)
        for i = 1:size(x,1)
            gap = isfinite(lastTimestamp) && ...
                (~isfinite(stamp(i)) || stamp(i)<=lastTimestamp || stamp(i)-lastTimestamp>3/cfg.fs);
            if ~isempty(packets)
                if ~isempty(previousPacket)
                    gap = gap || mod(packets(i)-previousPacket,256)~=source.packetStep;
                end
                previousPacket = packets(i);
            end
            if gap, clean = 0; losses = losses+1; end
            if ~isfinite(stamp(i)) || any(~isfinite(x(i,:)))
                clean = 0;
                continue
            end
            count = count+1;
            clean = clean+1;
            lastTimestamp = stamp(i);
            slot = mod(count-1,samples)+1;
            ring(slot,:) = x(i,:);
            times(slot) = stamp(i);
            if clean>=samples && mod(clean-samples,hop)==0
                order = [slot+1:samples 1:slot];
                data = ring(order,:);
                good = max(abs(data),[],'all')<=cfg.qualityPeakUV && ...
                    min(std(data,0,1))>=cfg.qualityFlatUV;
                windows = windows+1;
                callback(struct('eeg',data,'timestamps',times(order), ...
                    'valid',good,'sampleRate',cfg.fs,'channels',cfg.channels));
            end
        end
    end
end

function releaseBoard(board)
try
    board.stop_stream();
catch
    % prepare_session can succeed before a stream starts.
end
board.release_session();
end
