# Changelog

## voxitr (development version)

- [`voxit_prep()`](https://humlab-speech.github.io/voxitr/reference/voxit_prep.md)
  no longer stores the spectrogram to sum it, unless
  `spect_keep = TRUE`. It needs less memory. The measures are the same
  to about 1e-14. This needs a version of worldr with
  `envelope_power()`.
- [`voxit_prep()`](https://humlab-speech.github.io/voxitr/reference/voxit_prep.md)
  checks all its input before it computes anything.
- [`voxit_files()`](https://humlab-speech.github.io/voxitr/reference/voxit_files.md)
  has a new argument `cores` to analyse several recordings at the same
  time (not on Windows).
- [`voxit_files()`](https://humlab-speech.github.io/voxitr/reference/voxit_files.md)
  stops at once when two recordings would write to the same
  `_DataArray.csv`. Before, the last one silently replaced the others.
- [`voxit_files()`](https://humlab-speech.github.io/voxitr/reference/voxit_files.md)
  gives the path, not only the name, in the column `file` for recordings
  with the same name.
- [`voxit_files()`](https://humlab-speech.github.io/voxitr/reference/voxit_files.md)
  finds out that a recording has no voicing, or a single voiced stretch
  without `lenient = TRUE`, before the slow part of the analysis. Some
  recordings that have more than one problem now warn about another one
  of them.
- Warnings from
  [`voxit_files()`](https://humlab-speech.github.io/voxitr/reference/voxit_files.md)
  always start with the name of the recording.
- New vignette,
  [`vignette("voxitr")`](https://humlab-speech.github.io/voxitr/articles/voxitr.md),
  and example recordings in `inst/extdata`.
- [`voxit_analysis()`](https://humlab-speech.github.io/voxitr/reference/voxit_analysis.md)
  explains what is wrong when `s` is not a list from
  [`voxit_prep()`](https://humlab-speech.github.io/voxitr/reference/voxit_prep.md).
- Long recordings need less memory: 10 minutes at 48 kHz peak at 0.8 GB
  instead of 2.3 GB, with identical measures. This comes mostly from
  rsacc and worldr, so update those too.

## voxitr 0.1.0

- First version.
