# voxitr

Prosodic measures of recorded speech: pitch, intensity, pauses and
rhythm, as computed by the MATLAB toolbox
[Voxit](https://github.com/MillerLab-UCDavis/Voxit), without MATLAB.

## Install

``` r

# install.packages("remotes")
remotes::install_github("humlab-speech/voxitr")
```

This also installs [rsacc](https://github.com/humlab-speech/rsacc) and
[worldr](https://github.com/humlab-speech/worldr). Installing from
source needs a C++17 compiler, and on Linux the FFmpeg libraries for the
package av.

## Use

``` r

library(voxitr)
voxit_files("recordings")                          # a table with one row for each recording
voxit_files("recordings", output = "recordings")   # and the csv files that Voxit writes
```

[`vignette("voxitr")`](https://humlab-speech.github.io/voxitr/articles/voxitr.md)
explains the table (install with `build_vignettes = TRUE`).
[`?voxit_analysis`](https://humlab-speech.github.io/voxitr/reference/voxit_analysis.md)
describes all measures.

## Agreement with MATLAB

The 16 measures that Voxit writes to file agree with MATLAB to about
1e-14 in the tests. `QUIRKS.md` lists what differs from the MATLAB code
and which oddities are kept.

The tests compare with stored MATLAB output. `tools/matlab/run.sh` makes
it anew; it needs MATLAB with the Signal Processing and Statistics
toolboxes, and a checkout of Voxit.
