# Differences from the MATLAB code, and oddities kept

## Kept, because the output must be the same

- Acceleration is the difference of velocities, not divided by the frame
  period.
- `LongSilenceCount` compares durations in frames with a limit in
  seconds, so it counts silences of more than 3 frames.
- A pause includes only frames without voicing, however quiet the voiced
  frames are.
- The onset and offset of speech are the last frame of the first silence
  and the first of the last one, one frame too wide.
- For the complexity of syllables, the sequence ends at the last
  syllable, and long gaps are cut to 400 ms.
- A stretch of voicing is shorter by one frame than it should be
  wherever its duration is compared with a limit.
- Intensity statistics use voiced frames only.

## Errors in the original

- A recording with a single voiced stretch stops the original, at
  `voxitAnalysis.m` line 405. All five sustained vowels of superassp in
  the tests do this. So does a recording without any quiet frame. These
  stay errors, unless `lenient = TRUE`.
- [`voxit_files()`](https://humlab-speech.github.io/voxitr/reference/voxit_files.md)
  goes on after such an error, with a row of missing values and a
  warning. It looks for a single voiced stretch before the slow part of
  the analysis, so with more than one problem the warning may name
  another one than the original would.
- Line 282, `1:size(ixGpauses)`, is an error in recent versions of
  MATLAB, so there Gentle files cannot be used at all. The port does
  what older versions did. The reference comes from a copy with
  `1:size(ixGpauses,1)`.
- `xlsread` cannot read csv files on macOS, so there Drift and Gentle
  files cannot be used either. The reference comes from a stand-in
  (`tools/matlab/shim/xlsread.m`), not from `xlsread` on Windows.
- Drift and Gentle files are looked for next to the recording, not in
  the current folder.

## Different

- WORLD adds noise at the machine precision, which decides the intensity
  of digital silence (around -130 dB).
  [`voxit_prep()`](https://humlab-speech.github.io/voxitr/reference/voxit_prep.md)
  starts it as a new MATLAB session does. In MATLAB the second and later
  recordings of a run continue from where the previous one left the
  generator, so their frames of digital silence differ from those of a
  run on their own. The 16 reported measures do not use them, except
  through the 90th percentile of intensity and the search for pauses,
  where the difference has no effect.
- [`voxit_prep()`](https://humlab-speech.github.io/voxitr/reference/voxit_prep.md)
  does not resynthesise the signal; the original throws the result away.
- Results are returned, not saved as `_Vobj.mat` files, and the `file`
  column holds the name of the recording, or its path when several have
  the same name.
- [`voxit_files()`](https://humlab-speech.github.io/voxitr/reference/voxit_files.md)
  refuses recordings that would write to the same `_DataArray.csv`, such
  as `a.wav` and `a.flac`.
- Intensity is `colSums(s) / max(s)` instead of `colSums(s / max(s))`,
  which saves memory and changes the last digits only.
- Recordings are not copied to names without special characters, and
  code is not archived next to the data.

## Not ported

The folder dialogue (`voxit.m`) and `voxitMod.m`, which modifies
recordings.
