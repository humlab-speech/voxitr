# Prosodic measures of recordings

Give it a folder with recordings and get a table with one row for each
and the 16 measures of Voxit (MacArthur et al. 2018) . With `output` it
also writes the csv files that Voxit writes.

## Usage

``` r
voxit_files(path = ".", output = NULL, lenient = FALSE, cores = 1L)
```

## Arguments

- path:

  A folder, whose recordings are all analysed, or the paths of
  recordings.

- output:

  Folder for the csv files that Voxit writes:
  `voxitResults_<folder>.csv` with the returned table, and
  `<recording>_DataArray.csv` with the time, the F0 and whether there is
  speech in each frame. `NULL` writes nothing.

- lenient:

  Return measures for recordings that the original cannot handle.

- cores:

  Number of recordings to analyse at the same time. On Windows they are
  always analysed one by one.

## Value

A data frame with a row for each recording: `file` (the name, or the
path if several recordings have the same name), `f0Mean`,
`f0Range95percent`, `f0Entropy`, `f0MeanAbsVelocity`, `f0MeanAbsAccel`,
`PauseCount`, `PauseRate`, `PauseDutyCycle`, `MeanPauseDuration`,
`ComplexityAllPauses`, `ComplexitySyllables`, `ComplexityPhrases`,
`IntensitySegmentRange95percent`, `IntensityMeanAbsVelocity`,
`IntensityMeanAbsAccel` and `Dynamism`. See
[`voxit_analysis()`](https://humlab-speech.github.io/voxitr/reference/voxit_analysis.md)
for how to read them.

## Details

All common formats work: wav, flac, aiff, ogg, mp3, m4a and mp4. Only
the first channel is used. Uncompressed files give the values of MATLAB;
compressed ones may differ a little, because decoders do.

A recording that cannot be analysed gives a row of missing values and a
warning with the reason, and the others go on. The most common reason is
a single voiced stretch, as in a sustained vowel. Use `lenient = TRUE`
to get the measures that can be computed for those too.

With `output`, recordings need different names, apart from the extension
and upper or lower case, because the csv files are named after them. The
function stops before it computes anything if they do not.

## Data from Drift and Gentle

Files next to a recording `name.wav` called `name.drift.csv` and
`name.gentle.csv` are read too, and problems in them are reported. They
do not change the 16 measures; use
[`voxit_prep()`](https://humlab-speech.github.io/voxitr/reference/voxit_prep.md)
and
[`voxit_analysis()`](https://humlab-speech.github.io/voxitr/reference/voxit_analysis.md)
to get the measures based on them. The first has a header and the
columns time and F0. The second has no header and the columns word,
aligned word, start and end.

## References

MacArthur MJ, Zellou G, Miller LM (2018). “Beyond Poet Voice: Sampling
the (Non-) Performance Styles of 100 American Poets.” *Journal of
Cultural Analytics*, **3**(1).
[doi:10.22148/11039](https://doi.org/10.22148/11039) .

## See also

[`vignette("voxitr")`](https://humlab-speech.github.io/voxitr/articles/voxitr.md)
for a worked example.

## Examples

``` r
# Three synthetic recordings: varied pitch, flat pitch and a sustained vowel
folder <- system.file("extdata", package = "voxitr")
m <- voxit_files(folder, output = tempdir(), lenient = TRUE)
m[c("file", "f0Mean", "f0Range95percent", "PauseCount", "Dynamism")]
#>           file   f0Mean f0Range95percent PauseCount  Dynamism
#> 1   lively.wav 134.4016       1.63019009          2 17.639270
#> 2 monotone.wav 139.9451       0.24994473          2  6.329748
#> 3    vowel.wav 150.3352       0.04162654          0       NaN

contour <- read.csv(file.path(tempdir(), "lively_DataArray.csv"))
head(contour)
#>   time_s pitch_hz speech_no_speech
#> 1  0.000        0                0
#> 2  0.005        0                0
#> 3  0.010        0                0
#> 4  0.015        0                0
#> 5  0.020        0                0
#> 6  0.025        0                0
```
