# voxitr

A port of the Voxit toolbox: measures of pitch, intensity, pauses and rhythm of speech. Needs `worldr` and `rsacc`.

```r
library(voxitr)
voxit_files("recordings", output = "recordings")
```

The 16 measures that Voxit writes to file agree with MATLAB to about 1e-14.

`QUIRKS.md` lists what differs from the MATLAB code and which oddities are kept.

The tests compare with stored MATLAB output. `tools/matlab/run.sh` makes it anew; it needs MATLAB with the Signal
Processing and Statistics toolboxes, and a checkout of Voxit.
