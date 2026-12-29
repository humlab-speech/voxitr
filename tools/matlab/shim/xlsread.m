% xlsread() cannot read csv files on macOS. This stand-in returns what the original gives on Windows for the
% two layouts that voxitPrep reads: numeric columns (Drift, one header line) or two text columns before the
% numeric ones (Gentle, no header).
function [num, txt, raw] = xlsread(file)
raw = readcell(file, 'Delimiter', ',', 'NumHeaderLines', 0);
isnum = cellfun(@isnumeric, raw);
if any(isnum(:, 1)), rows = find(isnum(:, 1)); cols = 1:size(raw, 2); else, rows = 1:size(raw, 1); cols = 3:size(raw, 2); end
num = nan(numel(rows), numel(cols));
for i = 1:numel(rows)
    for j = 1:numel(cols), if isnum(rows(i), cols(j)), num(i, j) = raw{rows(i), cols(j)}; end, end
end
txt = raw(:, 1:min(2, end));
end
