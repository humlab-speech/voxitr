# voxitr: prosodic measures of the Voxit toolbox

Measures of pitch, intensity, pauses and rhythm of recorded speech, as
computed by the MATLAB toolbox Voxit (MacArthur et al. 2018) .

## Details

Start with
[`voxit_files()`](https://humlab-speech.github.io/voxitr/reference/voxit_files.md),
which takes a folder of recordings and returns a table with 16 measures.
For signals that are already in R, or to see the contours and all other
measures, use
[`voxit_prep()`](https://humlab-speech.github.io/voxitr/reference/voxit_prep.md)
and then
[`voxit_analysis()`](https://humlab-speech.github.io/voxitr/reference/voxit_analysis.md).

## References

MacArthur MJ, Zellou G, Miller LM (2018). “Beyond Poet Voice: Sampling
the (Non-) Performance Styles of 100 American Poets.” *Journal of
Cultural Analytics*, **3**(1).
[doi:10.22148/11039](https://doi.org/10.22148/11039) .

## See also

Useful links:

- <https://github.com/humlab-speech/voxitr>

- <https://humlab-speech.github.io/voxitr/>

- Report bugs at <https://github.com/humlab-speech/voxitr/issues>

## Author

**Maintainer**: Fredrik Nylén <fredrik.nylen@umu.se>
([ORCID](https://orcid.org/0000-0003-3373-0934))

Authors:

- Fredrik Nylén <fredrik.nylen@umu.se>
  ([ORCID](https://orcid.org/0000-0003-3373-0934))

Other contributors:

- Lee M. Miller (Author of the MATLAB toolbox Voxit that this package
  ports) \[contributor, copyright holder\]
