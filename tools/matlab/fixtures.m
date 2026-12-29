function fixtures(voxit_repo, wav_dir, out_dir, samples)
% Reference output of voxitPrep.m, voxitAnalysis.m and voxitAnalysisWrapper.m.
% Run through tools/matlab/run.sh.
maxNumCompThreads(1);
addpath(genpath(fullfile(voxit_repo, 'WORLD')), fullfile(voxit_repo, 'EllisPitchTracker'), fullfile(voxit_repo, 'Voxit'));
addpath(fullfile(fileparts(mfilename('fullpath')), 'shim'));
mex('-silent', 'CFLAGS=$CFLAGS -ffp-contract=off', '-outdir', out_dir, fullfile(voxit_repo, 'EllisPitchTracker', 'autocorr.c')); addpath(out_dir);
% Recent versions of MATLAB refuse 1:size(v); a copy of voxitAnalysis.m with 1:size(v,1) stands in for the original
c = fileread(fullfile(voxit_repo, 'Voxit', 'voxitAnalysis.m')); n = strrep(c, '1:size(ixGpauses) ', '1:size(ixGpauses,1) ');
assert(~strcmp(c, n)); f = fopen(fullfile(out_dir, 'voxitAnalysis.m'), 'w'); fwrite(f, n); fclose(f); rehash;
w = fullfile(out_dir, '_work'); mkdir(w); old = cd(w); back = onCleanup(@() cd(old));

% Whole recordings, the second with Drift and Gentle files
files = {'addf8', 'arctic_a0007', 'addf8x6'};
for k = 1:3, copyfile(fullfile(wav_dir, [files{k} '.wav']), w); end
f = fopen('arctic_a0007.drift.csv', 'w'); fprintf(f, 'time,f0\n');
for i = 0:280, fprintf(f, '%.2f,%.3f\n', i / 100, (mod(i, 90) > 25) * (120 + 30 * sin(i / 9))); end
fclose(f);
f = fopen('arctic_a0007.gentle.csv', 'w');
fprintf(f, 'one,one,0.57,0.81\ntwo,two,0.94,1.1\nthree,,,\nfour,four,1.29,1.58\nfive,five,1.91,2.32\nsix,six,2.35,2.64\n'); fclose(f);
for k = 1:3
    rng('default'); S = voxitPrep(w, [files{k} '.wav']);   % as in a new session
    d = fullfile(out_dir, files{k}); mkdir(d);
    put(d, 'x', S.waveform);
    dump(d, S, voxitAnalysis([files{k} '_Vobj.mat'], 1));
end
try, voxitAnalysisWrapper; catch e, disp(e.message); end
mkdir(fullfile(out_dir, 'csv')); copyfile('*.csv', fullfile(out_dir, 'csv'));

% The sustained vowels of superassp: contours only, because voxitAnalysis stops on every one of them
for n = {'a1.wav', 'a2.flac', 'a4.aiff', 'a32b.wav', 'a64b.wav'}
    copyfile(fullfile(samples, 'sustained', n{1}), w); rng('default'); S = voxitPrep(w, n{1}); [~, r] = fileparts(n{1});
    d = fullfile(out_dir, ['sample_' strrep(n{1}, '.', '_')]); mkdir(d);
    put(d, 'x', S.waveform(1:50:end)); put(d, 'fs', S.samplingFrequency); put(d, 'f0', S.SAcC.f0);
    put(d, 'world_f0', S.f0_parameter.f0); put(d, 'linPower', S.spectrum_parameter.linPower);
    try, voxitAnalysis([r '_Vobj.mat']); ok = 1; catch e, disp(e.message); ok = 0; end
    put(d, 'analysed', ok);
end

% Made-up contours that reach the special cases
rng(3); n = 1200; t = (0:n-1) * .005;
runs = {[100 180; 200 230; 420 700; 715 718; 900 1100], ...  % mixed
        [50 400; 460 800; 1000 1150], ...                    % no stretch short enough to be a syllable
        [40 50; 60 75; 90 105; 700 712], ...                 % none long enough for velocity
        [1 60; 300 330; 331 333; 640 1200]};                 % voiced at both ends
for k = 1:4
    S = struct; S.samplingFrequency = 16000; S.f0_parameter.temporal_positions = t;
    v = zeros(n, 1); for r = runs{k}', v(r(1):r(2)) = 1; end
    S.SAcC.vuv = v; S.SAcC.f0 = v .* (150 + 40 * sin((1:n)' / 37) + 5 * rand(n, 1));
    S.spectrum_parameter.linPower = (v * 20 + .3) .* exp(randn(n, 1) / 2) .* (1 + 5 * (mod((1:n)', 170) > 140));
    if k == 1
        G = [.5 .81; .94 1.1; NaN NaN; 1.29 1.58; 1.7 1.75; 5.0 5.5];
        S.gentle.Gnum = G; S.gentle.Gtxt = cell(6, 2); S.gentle.Gtimes = G; S.gentle.fsG = 100;
    end
    save('syn.mat', 'S', '-v7.3');
    d = fullfile(out_dir, sprintf('made%d', k)); mkdir(d);
    dump(d, S, voxitAnalysis('syn.mat'));
end
end

function dump(d, S, A)
A = A.analysis;
put(d, 'in_fs', S.samplingFrequency); put(d, 'in_t', S.f0_parameter.temporal_positions);
put(d, 'in_f0', S.SAcC.f0); put(d, 'in_vuv', S.SAcC.vuv); put(d, 'in_linPower', S.spectrum_parameter.linPower);
if isfield(S, 'drift'), for n = {'f0drift', 'tdrift', 'f0interp', 'vuvinterp'}, put(d, ['in_' n{1}], S.drift.(n{1})); end, end
if isfield(S, 'gentle'), put(d, 'in_Gtimes', S.gentle.Gtimes); put(d, 'in_Gwords', size(S.gentle.Gtxt, 1)); end
for n = fieldnames(A)', if isnumeric(A.(n{1})), put(d, ['out_' n{1}], A.(n{1})); end, end
end

function put(d, n, v)
fid = fopen(fullfile(d, sprintf('%s_%dx%d.bin', n, size(v, 1), size(v, 2))), 'w', 'ieee-le');
fwrite(fid, v, 'double'); fclose(fid);
end
