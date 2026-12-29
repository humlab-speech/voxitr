# Voxit's measures of pitch, intensity, pauses and rhythm

Computes all measures of Voxit (MacArthur et al. 2018) from the contours
that
[`voxit_prep()`](https://humlab-speech.github.io/voxitr/reference/voxit_prep.md)
returns.
[`voxit_files()`](https://humlab-speech.github.io/voxitr/reference/voxit_files.md)
reports the 16 most important ones for recordings on disk.

## Usage

``` r
voxit_analysis(s, lenient = FALSE)
```

## Arguments

- s:

  A list from
  [`voxit_prep()`](https://humlab-speech.github.io/voxitr/reference/voxit_prep.md).

- lenient:

  Return measures for recordings that the original cannot handle.

## Value

A list with the names of the original.

- Settings:

  `dminvoice`, `dminpause`, `dmaxpause` (s) and `pausethresh` (dB).

- Pitch:

  `t`, `f0` (Hz), `f0Mean` (Hz), `f0Range` and `f0Range95percent`
  (octaves), `f0Kurtosis` (0 for a normal distribution), `f0Entropy`
  (bits), `f0Velocity` (octaves/s) and its `f0MeanVelocity`,
  `f0MeanAbsVelocity`, `f0SignMeanVelocity`, `f0StdVelocity` and
  `f0SkewnessVelocity`, `f0Accel` and its `f0MeanAccel`,
  `f0MeanAbsAccel`, `f0SignMeanAccel` and `f0StdAccel`.

- Pauses:

  `pausebounds` (first and last frame of each), `PauseDurations` (s),
  `PauseCount`, `PauseRate` (per second), `PauseDutyCycle` (proportion
  of time), `MeanPauseDuration`, and `PauseCount`, `PauseRate` and
  `PauseMean` followed by `100`, `250`, `500`, `1000` or `2000` for
  pauses of at least that many ms. `LongSilenceCount` counts silences of
  more than 3 frames; the original meant 3 seconds.

- Intensity:

  `Intensity` (dB), `IntensityMean`, `IsegmentMeans` (dB, one per voiced
  stretch), `IntensitySegmentRange95percent` (dB), `IntensityVelocity`
  (dB/s) and `IntensityAccel` with the same summaries as for pitch,
  except skewness.

- Rhythm:

  `ComplexityAllPauses`, `ComplexitySyllables` (`NaN` without
  syllables), `ComplexityPhrases`.

- Correlation:

  `Corrf0Intensity` and `Corrf0IntensityPvalue`, between log F0 and
  intensity in the louder half of the voiced frames.

- Composite:

  `Dynamism`.

- Contours:

  `vuv` (1 when voiced) and `sps` (1 in speech, 0 in pauses).

- With Drift data:

  The pitch measures of the Drift contour, with the prefix `Drift`.

- With Gentle data:

  `wpm` (words per minute), `Gentlesps`, `GentlespsCrop`,
  `GentleComplexityAllPauses`, and the pause measures from the gaps
  between words, with the prefix `Gentle`.

Accelerations are differences of velocity that are not divided by the
frame period, as in the original, so they are in octaves (or dB) per
second per frame.

## Reading the measures

- `f0Mean`:

  Typical pitch in Hz: the mean of log F0, turned back into Hz.

- `f0Range95percent`:

  Pitch range in octaves without the most extreme 5% of frames. 1 means
  that the top has twice the frequency of the bottom.

- `f0Entropy`:

  How evenly pitch is spread over the octave below and the octave above
  the mean. 0 when all frames share one step of 0.08 octaves, at most
  4.64 when all 25 steps are used equally.

- `f0MeanAbsVelocity`, `f0MeanAbsAccel`:

  Speed of pitch change, up or down, and how fast that speed changes. 0
  for a constant pitch.

- `PauseCount`, `PauseRate`, `MeanPauseDuration`, `PauseDutyCycle`:

  Number of pauses, pauses per second, their mean length in seconds, and
  the proportion of the time they take, from 0 to 1. The count grows
  with the length of the recording, so compare rates between recordings
  of different length.

- `ComplexityAllPauses`, `ComplexitySyllables`, `ComplexityPhrases`:

  How irregular the pattern is of speech and pauses, of short voiced
  stretches, and of phrases. Low when the pattern repeats itself, around
  100 when it is as unpredictable as tosses of a coin. See
  [`lz_complexity()`](https://humlab-speech.github.io/voxitr/reference/lz_complexity.md).

- `IntensitySegmentRange95percent`:

  Difference in dB between the loudest and the softest voiced stretches.

- `IntensityMeanAbsVelocity`, `IntensityMeanAbsAccel`:

  As for pitch, for changes of intensity.

- `Dynamism`:

  One number that rises with the speed and spread of pitch and with the
  irregularity of rhythm:
  `f0MeanAbsVelocity * f0Entropy + 0.439 * (ComplexitySyllables + ComplexityPhrases) / 2`.

## Recordings that cannot be analysed

The original stops with an error when a recording has a single voiced
stretch, as a sustained vowel does, or no frame that is quiet enough for
a pause. By default so does this function. With `lenient = TRUE` it
returns the measures anyway: the one stretch is then the one phrase, and
the pause count is 0. Measures that need pauses or syllables stay `NaN`:
`MeanPauseDuration`, and for a stretch of 400 ms or more
`ComplexitySyllables` and with it `Dynamism`. A recording without
voicing is always an error.

## Method

Velocity and acceleration are computed inside voiced stretches longer
than 100 ms, for pitch after Savitzky-Golay smoothing (Savitzky and
Golay 1964) over 7 frames. A pause is 100 ms to 3 s of unvoiced frames
more than 10 dB below the 90th percentile of intensity; silence at
either end does not count. For complexity, a syllable is a voiced
stretch shorter than 400 ms, and a phrase is voicing with gaps shorter
than 400 ms filled.

## References

MacArthur MJ, Zellou G, Miller LM (2018). “Beyond Poet Voice: Sampling
the (Non-) Performance Styles of 100 American Poets.” *Journal of
Cultural Analytics*, **3**(1).
[doi:10.22148/11039](https://doi.org/10.22148/11039) .  
  
Savitzky A, Golay MJE (1964). “Smoothing and Differentiation of Data by
Simplified Least Squares Procedures.” *Analytical Chemistry*, **36**(8),
1627–1639.
[doi:10.1021/ac60214a047](https://doi.org/10.1021/ac60214a047) .

## See also

[`voxit_files()`](https://humlab-speech.github.io/voxitr/reference/voxit_files.md)
for recordings on disk.

## Examples

``` r
# Three voiced stretches in 4 seconds
vuv <- numeric(800)
vuv[c(50:200, 260:300, 400:700)] <- 1
s <- list(
  samplingFrequency = 16000,
  f0_parameter = list(temporal_positions = (0:799) * 0.005),
  SAcC = list(f0 = vuv * (150 + 30 * sin(1:800 / 40)), vuv = vuv),
  spectrum_parameter = list(linPower = 0.1 + vuv * (2 + sin(1:800 / 25)))
)
a <- voxit_analysis(s)
a[c("f0Mean", "f0Entropy", "PauseCount", "Dynamism")]
#> $f0Mean
#> [1] 147.3633
#> 
#> $f0Entropy
#> [1] 3.078997
#> 
#> $PauseCount
#> [1] 2
#> 
#> $Dynamism
#> [1] 6.075256
#> 
```
