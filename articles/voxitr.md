# From a folder of recordings to a table of measures

``` r

library(voxitr)
```

The package comes with three short synthetic recordings. `lively.wav`
and `monotone.wav` have the same syllables and pauses, but the pitch
moves much more in the first. `vowel.wav` is one sustained vowel.

``` r

folder <- system.file("extdata", package = "voxitr")
list.files(folder)
#> [1] "lively.wav"   "monotone.wav" "vowel.wav"
```

## Measure a folder

Point
[`voxit_files()`](https://humlab-speech.github.io/voxitr/reference/voxit_files.md)
at a folder. It returns one row for each recording.

``` r

m <- voxit_files(folder)
#> Warning: vowel.wav: The recording has a single voiced stretch, which the
#> original cannot handle. Try `lenient = TRUE`.
m[1:6]
#>           file   f0Mean f0Range95percent f0Entropy f0MeanAbsVelocity
#> 1   lively.wav 134.4016        1.6301901  4.190372         2.9650701
#> 2 monotone.wav 139.9451        0.2499447  1.918046         0.4859126
#> 3    vowel.wav       NA               NA        NA                NA
#>   f0MeanAbsAccel
#> 1      0.9467610
#> 2      0.3145461
#> 3             NA
```

The vowel gave a row of missing values, and the warning says why. More
about that [below](#lenient).

To keep the results, give a folder for the output. You then also get the
pitch contour of each recording:

``` r

out <- file.path(tempdir(), "voxit")
dir.create(out)
m <- voxit_files(folder, output = out)
list.files(out)
#> [1] "lively_DataArray.csv"     "monotone_DataArray.csv"  
#> [3] "voxitResults_extdata.csv"
```

With many recordings, `cores` analyses several at the same time (not on
Windows), for example `voxit_files(folder, cores = 4)`.

## Read the measures

It is easier to compare recordings side by side:

``` r

speech <- m[m$file != "vowel.wav", ]
side <- t(speech[-1])
colnames(side) <- speech$file
round(side, 2)
#>                                lively.wav monotone.wav
#> f0Mean                             134.40       139.95
#> f0Range95percent                     1.63         0.25
#> f0Entropy                            4.19         1.92
#> f0MeanAbsVelocity                    2.97         0.49
#> f0MeanAbsAccel                       0.95         0.31
#> PauseCount                           2.00         2.00
#> PauseRate                            0.31         0.31
#> PauseDutyCycle                       0.14         0.14
#> MeanPauseDuration                    0.47         0.47
#> ComplexityAllPauses                  5.55         5.55
#> ComplexitySyllables                 19.00        19.83
#> ComplexityPhrases                    4.76         4.76
#> IntensitySegmentRange95percent      11.30        10.63
#> IntensityMeanAbsVelocity           315.21       321.03
#> IntensityMeanAbsAccel              216.71       177.03
#> Dynamism                            17.64         6.33
```

**Pitch.** `f0Mean` is the typical pitch in Hz. `f0Range95percent` is
the range in octaves, where 1 means that the highest pitch has twice the
frequency of the lowest. `f0MeanAbsVelocity` is the speed of pitch
change in octaves per second, up or down. Both are much larger in the
lively recording. So is `f0Entropy`, which is 0 when the pitch stays at
one level, and at most 4.64 when it is spread evenly over two octaves.

**Pauses.** `PauseCount` is their number, `PauseRate` their number per
second and `PauseDutyCycle` the proportion of the time that they take.
Only silences of 100 ms to 3 s inside the speech count. The recordings
have the same pauses, so the values agree.

**Intensity.** `IntensitySegmentRange95percent` is the difference in dB
between the loudest and the softest voiced stretches.

**Rhythm.** The three `Complexity` measures are low when the pattern of
speech and silence repeats itself, and around 100 when it is random.
They fall with the length of the recording, so compare recordings of
similar length.

**Dynamism** combines the speed and spread of pitch with the complexity
of rhythm. Here the rhythm is nearly the same, so the difference comes
from pitch.

[`?voxit_analysis`](https://humlab-speech.github.io/voxitr/reference/voxit_analysis.md)
describes all measures.

## Look at the contours

Before trusting a number, look at the contour it comes from.

``` r

op <- par(mfrow = c(2, 1), mar = c(4, 4, 2, 1))
for (name in c("lively", "monotone")) {
  d <- read.csv(file.path(out, paste0(name, "_DataArray.csv")))
  f0 <- ifelse(d$pitch_hz > 0, d$pitch_hz, NA)
  plot(d$time_s, f0, type = "n", log = "y", ylim = c(70, 300), main = name, xlab = "Time (s)", ylab = "F0 (Hz)")
  silent <- d$speech_no_speech == 0
  rect(d$time_s[silent], 60, d$time_s[silent] + 0.005, 400, col = "grey90", border = NA)
  points(d$time_s, f0, pch = 16, cex = 0.4)
  box()
}
```

![Pitch contours of the two recordings. The lively one moves between
about 70 and 260 Hz, the monotone one stays near 140 Hz. Pauses are
shaded at the same places in
both.](voxitr_files/figure-html/contours-1.png)

``` r

par(op)
```

The grey areas are pauses, and silence before and after the speech.
Points far from the rest are often errors of the pitch tracker. They
make the range and the velocity larger.

For signals that are already in R, use the two steps behind
[`voxit_files()`](https://humlab-speech.github.io/voxitr/reference/voxit_files.md):

``` r

contours <- voxit_prep(x, fs)          # x: samples of one channel, fs: sampling frequency in Hz
measures <- voxit_analysis(contours)
measures$Dynamism
```

## When to use `lenient`

Voxit is made for connected speech. The original stops when a recording
has a single voiced stretch, or no frame that is quiet enough for a
pause. By default
[`voxit_files()`](https://humlab-speech.github.io/voxitr/reference/voxit_files.md)
treats such recordings as failed, so that results equal those of the
original. With `lenient = TRUE` you get the measures that can be
computed:

``` r

v <- voxit_files(file.path(folder, "vowel.wav"), lenient = TRUE)
v[c("f0Mean", "f0Range95percent", "PauseCount", "MeanPauseDuration", "ComplexitySyllables", "Dynamism")]
#>     f0Mean f0Range95percent PauseCount MeanPauseDuration ComplexitySyllables
#> 1 150.3352       0.04162654          0               NaN                 NaN
#>   Dynamism
#> 1      NaN
```

The measures of pitch are there. Those of rhythm are missing or say
little, because there is no rhythm to measure: a vowel this long is not
a syllable to Voxit, so `ComplexitySyllables` and with it `Dynamism` do
not exist. Use `lenient` for pitch and intensity in short or sustained
recordings, and leave it off when you want to know which recordings do
not suit Voxit. Recordings that can be analysed without it get the same
values with it.

A recording without any voicing always fails.
