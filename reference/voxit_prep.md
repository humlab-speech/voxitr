# Pitch, voicing and intensity contours for Voxit

Turns a signal into the contours that
[`voxit_analysis()`](https://humlab-speech.github.io/voxitr/reference/voxit_analysis.md)
measures. Use it for signals that are already in R, or to plot the
contours. For recordings on disk,
[`voxit_files()`](https://humlab-speech.github.io/voxitr/reference/voxit_files.md)
does both steps.

## Usage

``` r
voxit_prep(
  x,
  fs,
  drift = NULL,
  gentle = NULL,
  spect_keep = FALSE,
  sacc_resynth = FALSE
)
```

## Arguments

- x:

  Numeric vector with the samples of one channel, between -1 and 1.

- fs:

  Sampling frequency in Hz, a whole number.

- drift:

  Optional output of the pitch tracker Drift: a data frame with times in
  seconds (multiples of 10 ms) in the first column and F0 in Hz, 0 when
  unvoiced, in the second.

- gentle:

  Optional output of the forced aligner Gentle: a data frame with one
  row per word and the columns `start` and `end`, in seconds (multiples
  of 10 ms), `NA` for words that were not aligned.

- spect_keep:

  Also return the spectral envelope and the aperiodicity.

- sacc_resynth:

  Replace the F0 of WORLD in `f0_parameter` by that of SAcC where SAcC
  finds voicing.

## Value

A list for
[`voxit_analysis()`](https://humlab-speech.github.io/voxitr/reference/voxit_analysis.md):

- `samplingFrequency`:

  Sampling frequency in Hz.

- `f0_parameter`:

  List of `temporal_positions` (s), `f0` (Hz) and `vuv` (1 when voiced)
  from WORLD.

- `spectrum_parameter`:

  List with `linPower`, the intensity of each frame, and with
  `spect_keep` also `spectrogram`.

- `source_parameter`:

  With `spect_keep`, list with `aperiodicity`.

- `SAcC`:

  List of `f0` and `vuv` from SAcC in the frames of WORLD.

- `drift`, `gentle`:

  The optional input in the form that the analysis needs.

## Details

`p$f0_parameter$temporal_positions` holds the times of the frames, 5 ms
apart. `p$SAcC$f0` and `p$spectrum_parameter$linPower` hold the pitch
and intensity that the measures are based on. Intensity is relative to
the largest value in the spectral envelope of the recording, so it can
be compared within a recording, not between recordings.

The input is checked before anything is computed. A minute of speech
takes about 2 seconds.

## Method

Pitch and voicing come from SAcC (Lee and Ellis 2012) through
[`rsacc::sacc()`](https://humlab-speech.github.io/rsacc/reference/sacc.html),
every 10 ms. A frame between two voiced ones gets their mean F0; next to
an unvoiced one it is unvoiced. Intensity is the sum over frequency of
the spectral envelope of WORLD (Morise et al. 2016) , see
[`worldr::harvest()`](https://humlab-speech.github.io/worldr/reference/harvest.html)
and
[`worldr::cheaptrick()`](https://humlab-speech.github.io/worldr/reference/cheaptrick.html).

## References

Lee BS, Ellis DPW (2012). “Noise Robust Pitch Tracking by Subband
Autocorrelation Classification.” In *Interspeech 2012*, 707–710.
[doi:10.21437/Interspeech.2012-221](https://doi.org/10.21437/Interspeech.2012-221)
.  
  
Morise M, Yokomori F, Ozawa K (2016). “WORLD: A Vocoder-Based
High-Quality Speech Synthesis System for Real-Time Applications.” *IEICE
Transactions on Information and Systems*, **E99.D**(7), 1877–1884.
[doi:10.1587/transinf.2015EDP7457](https://doi.org/10.1587/transinf.2015EDP7457)
.

## See also

[`voxit_analysis()`](https://humlab-speech.github.io/voxitr/reference/voxit_analysis.md)

## Examples

``` r
fs <- 16000
t <- seq(0, 1.5, by = 1 / fs)
f0 <- 120 + 20 * sin(2 * pi * t)
x <- 0.1 * rowSums(sapply(1:10, function(h) sin(2 * pi * h * cumsum(f0) / fs) / h))
x <- x * (t < 0.5 | t > 0.8) + 1e-4 * sin(1e5 * t^2)
p <- voxit_prep(x, fs)
plot(p$f0_parameter$temporal_positions, p$SAcC$f0, xlab = "Time (s)", ylab = "F0 (Hz)")
```
