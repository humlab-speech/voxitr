#' voxitr: prosodic measures of the Voxit toolbox
#'
#' Measures of pitch, intensity, pauses and rhythm of recorded speech, as computed by the
#' MATLAB toolbox Voxit \insertCite{MacArthur2018}{voxitr}.
#'
#' Start with [voxit_files()], which takes a folder of recordings and returns a table with 16
#' measures. For signals that are already in R, or to see the contours and all other measures, use
#' [voxit_prep()] and then [voxit_analysis()].
#'
#' @references \insertAllCited{}
#' @useDynLib voxitr, .registration = TRUE
#' @importFrom Rcpp evalCpp
#' @importFrom Rdpack reprompt
#' @importFrom stats cor pt quantile sd
#' @importFrom utils read.csv tail write.csv
#' @keywords internal
"_PACKAGE"

no_voicing <- "No voiced frames."
single_stretch <- "The recording has a single voiced stretch, which the original cannot handle. Try `lenient = TRUE`."

# The measures that voxitAnalysisWrapper.m writes to file
csv_measures <- c("f0Mean", "f0Range95percent", "f0Entropy", "f0MeanAbsVelocity", "f0MeanAbsAccel",
  "PauseCount", "PauseRate", "PauseDutyCycle", "MeanPauseDuration", "ComplexityAllPauses",
  "ComplexitySyllables", "ComplexityPhrases", "IntensitySegmentRange95percent",
  "IntensityMeanAbsVelocity", "IntensityMeanAbsAccel", "Dynamism")

#' Pitch, voicing and intensity contours for Voxit
#'
#' Turns a signal into the contours that [voxit_analysis()] measures. Use it for signals that
#' are already in R, or to plot the contours. For recordings on disk, [voxit_files()] does both steps.
#'
#' `p$f0_parameter$temporal_positions` holds the times of the frames, 5 ms apart. `p$SAcC$f0`
#' and `p$spectrum_parameter$linPower` hold the pitch and intensity that the measures are based on.
#' Intensity is relative to the largest value in the spectral envelope of the recording, so it can be
#' compared within a recording, not between recordings.
#'
#' The input is checked before anything is computed. A minute of speech takes about 2 seconds.
#'
#' @section Method:
#' Pitch and voicing come from SAcC \insertCite{Lee2012}{voxitr} through [rsacc::sacc()], every
#' 10 ms. A frame between two voiced ones gets their mean F0; next to an unvoiced one it is unvoiced.
#' Intensity is the sum over frequency of the spectral envelope of WORLD
#' \insertCite{Morise2016}{voxitr}, see [worldr::harvest()] and [worldr::cheaptrick()].
#'
#' @param x Numeric vector with the samples of one channel, between -1 and 1.
#' @param fs Sampling frequency in Hz, a whole number.
#' @param drift Optional output of the pitch tracker Drift: a data frame with
#'   times in seconds (multiples of 10 ms) in the first column and F0 in Hz, 0
#'   when unvoiced, in the second.
#' @param gentle Optional output of the forced aligner Gentle: a data frame with
#'   one row per word and the columns `start` and `end`, in seconds (multiples of
#'   10 ms), `NA` for words that were not aligned.
#' @param spect_keep Also return the spectral envelope and the aperiodicity.
#' @param sacc_resynth Replace the F0 of WORLD in `f0_parameter` by that of SAcC
#'   where SAcC finds voicing.
#'
#' @returns A list for [voxit_analysis()]:
#'   \describe{
#'     \item{`samplingFrequency`}{Sampling frequency in Hz.}
#'     \item{`f0_parameter`}{List of `temporal_positions` (s), `f0` (Hz) and `vuv`
#'       (1 when voiced) from WORLD.}
#'     \item{`spectrum_parameter`}{List with `linPower`, the intensity of each
#'       frame, and with `spect_keep` also `spectrogram`.}
#'     \item{`source_parameter`}{With `spect_keep`, list with `aperiodicity`.}
#'     \item{`SAcC`}{List of `f0` and `vuv` from SAcC in the frames of WORLD.}
#'     \item{`drift`, `gentle`}{The optional input in the form that the analysis
#'       needs.}
#'   }
#' @references \insertAllCited{}
#' @seealso [voxit_analysis()]
#' @examples
#' fs <- 16000
#' t <- seq(0, 1.5, by = 1 / fs)
#' f0 <- 120 + 20 * sin(2 * pi * t)
#' x <- 0.1 * rowSums(sapply(1:10, function(h) sin(2 * pi * h * cumsum(f0) / fs) / h))
#' x <- x * (t < 0.5 | t > 0.8) + 1e-4 * sin(1e5 * t^2)
#' p <- voxit_prep(x, fs)
#' plot(p$f0_parameter$temporal_positions, p$SAcC$f0, xlab = "Time (s)", ylab = "F0 (Hz)")
#' @export
voxit_prep <- function(x, fs, drift = NULL, gentle = NULL, spect_keep = FALSE, sacc_resynth = FALSE) {
  times <- check_input(x, fs, drift, gentle)
  prepare(x, fs, rsacc::sacc(x, fs), drift, times, spect_keep, sacc_resynth)
}

# Stops for unusable input before anything is computed. Returns the rounded times in `gentle`.
check_input <- function(x, fs, drift, gentle) {
  if (!is.numeric(x) || !is.null(dim(x)) || length(x) < 2L || !is.finite(min(x)) || !is.finite(max(x)))
    stop("`x` must be a numeric vector of finite samples (one channel).", call. = FALSE)
  if (!is.numeric(fs) || length(fs) != 1L || !is.finite(fs) || fs < 1 || fs != round(fs))
    stop("`fs` must be a single whole number above 0.", call. = FALSE)
  if (!is.null(drift) &&
      (!is.data.frame(drift) || ncol(drift) < 2L || !is.numeric(drift[[1]]) || !is.numeric(drift[[2]])))
    stop("`drift` must be a data frame with numeric times and F0 in its first two columns.", call. = FALSE)
  if (is.null(gentle)) return(NULL)
  if (!is.data.frame(gentle) || !is.numeric(gentle$start) || !is.numeric(gentle$end) || all(is.na(gentle$end)))
    stop("`gentle` must be a data frame with the numeric columns `start` and `end`.", call. = FALSE)
  times <- mround(cbind(gentle$start, gentle$end) * 1e4) / 1e4
  if (any(abs(times * 100 - round(times * 100)) > 1e-6, na.rm = TRUE))
    stop("The times in `gentle` must be multiples of 10 ms.", call. = FALSE)
  times
}

# voxit_prep() after the checks, from the result of rsacc::sacc()
prepare <- function(x, fs, sacc, drift, times, spect_keep = FALSE, sacc_resynth = FALSE) {
  world <- worldr::harvest(x, fs)
  t <- world$temporal_positions
  t_sacc <- mround(sacc$temporal_positions * 1000) / 1000
  s <- list(samplingFrequency = fs, f0_parameter = world[c("temporal_positions", "f0", "vuv")])
  if (spect_keep) {
    sp <- worldr::cheaptrick(x, fs, world)$spectrogram
    s$spectrum_parameter <- list(linPower = colSums(sp) / max(sp), spectrogram = sp)
    s$source_parameter <- list(aperiodicity = worldr::d4c(x, fs, world)$aperiodicity)
  } else {
    s$spectrum_parameter <- list(linPower = worldr::envelope_power(x, fs, world))
  }
  f0 <- to_grid(t_sacc, sacc$f0, t)
  s$SAcC <- list(f0 = f0, vuv = as.numeric(f0 > 0))
  if (sacc_resynth) {
    s$f0_parameter$f0[f0 > 0] <- f0[f0 > 0]
    s$f0_parameter$vuv[f0 > 0] <- 1
  }
  if (!is.null(drift)) {
    f0 <- drift[[2]][match(t_sacc, drift[[1]])]
    f0[is.na(f0)] <- 0
    interp <- to_grid(t_sacc, f0, t)
    s$drift <- list(tdrift = t_sacc, f0drift = f0, vuvdrift = as.numeric(f0 > 0),
                    f0interp = interp, vuvinterp = as.numeric(interp > 0))
  }
  if (!is.null(times)) s$gentle <- list(Gtimes = times, fsG = 100)
  s
}

#' Voxit's measures of pitch, intensity, pauses and rhythm
#'
#' Computes all measures of Voxit \insertCite{MacArthur2018}{voxitr} from the contours that
#' [voxit_prep()] returns. [voxit_files()] reports the 16 most important ones for recordings on disk.
#'
#' @section Reading the measures:
#' \describe{
#'   \item{`f0Mean`}{Typical pitch in Hz: the mean of log F0, turned back into Hz.}
#'   \item{`f0Range95percent`}{Pitch range in octaves without the most extreme 5% of frames. 1 means that the top
#'     has twice the frequency of the bottom.}
#'   \item{`f0Entropy`}{How evenly pitch is spread over the octave below and the octave above the mean. 0 when all
#'     frames share one step of 0.08 octaves, at most 4.64 when all 25 steps are used equally.}
#'   \item{`f0MeanAbsVelocity`, `f0MeanAbsAccel`}{Speed of pitch change, up or down, and how fast that speed
#'     changes. 0 for a constant pitch.}
#'   \item{`PauseCount`, `PauseRate`, `MeanPauseDuration`, `PauseDutyCycle`}{Number of pauses, pauses per
#'     second, their mean length in seconds, and the proportion of the time they take, from 0 to 1. The count
#'     grows with the length of the recording, so compare rates between recordings of different length.}
#'   \item{`ComplexityAllPauses`, `ComplexitySyllables`, `ComplexityPhrases`}{How irregular the pattern is of speech and
#'     pauses, of short voiced stretches, and of phrases. Low when the pattern repeats itself, around 100 when it
#'     is as unpredictable as tosses of a coin. See [lz_complexity()].}
#'   \item{`IntensitySegmentRange95percent`}{Difference in dB between the loudest and the softest voiced
#'     stretches.}
#'   \item{`IntensityMeanAbsVelocity`, `IntensityMeanAbsAccel`}{As for pitch, for changes of intensity.}
#'   \item{`Dynamism`}{One number that rises with the speed and spread of pitch and with the irregularity of
#'     rhythm: `f0MeanAbsVelocity * f0Entropy + 0.439 * (ComplexitySyllables + ComplexityPhrases) / 2`.}
#' }
#'
#' @section Recordings that cannot be analysed:
#' The original stops with an error when a recording has a single voiced stretch, as a sustained vowel
#' does, or no frame that is quiet enough for a pause. By default so does this function. With `lenient = TRUE` it
#' returns the measures anyway: the one stretch is then the one phrase, and the pause count is 0. Measures
#' that need pauses or syllables stay `NaN`: `MeanPauseDuration`, and for a stretch of 400 ms or more
#' `ComplexitySyllables` and with it `Dynamism`. A recording without voicing is always an error.
#'
#' @section Method:
#' Velocity and acceleration are computed inside voiced stretches longer than 100 ms, for pitch after
#' Savitzky-Golay smoothing \insertCite{Savitzky1964}{voxitr} over 7 frames. A pause is 100 ms to 3 s of
#' unvoiced frames more than 10 dB below the 90th percentile of intensity; silence at either end does not count.
#' For complexity, a syllable is a voiced stretch shorter than 400 ms, and a phrase is voicing with gaps
#' shorter than 400 ms filled.
#'
#' @param s A list from [voxit_prep()].
#' @param lenient Return measures for recordings that the original cannot handle.
#'
#' @returns A list with the names of the original.
#'   \describe{
#'     \item{Settings}{`dminvoice`, `dminpause`, `dmaxpause` (s) and `pausethresh`
#'       (dB).}
#'     \item{Pitch}{`t`, `f0` (Hz), `f0Mean` (Hz), `f0Range` and `f0Range95percent`
#'       (octaves), `f0Kurtosis` (0 for a normal distribution), `f0Entropy` (bits),
#'       `f0Velocity` (octaves/s) and its `f0MeanVelocity`, `f0MeanAbsVelocity`,
#'       `f0SignMeanVelocity`, `f0StdVelocity` and `f0SkewnessVelocity`, `f0Accel` and
#'       its `f0MeanAccel`, `f0MeanAbsAccel`, `f0SignMeanAccel` and `f0StdAccel`.}
#'     \item{Pauses}{`pausebounds` (first and last frame of each), `PauseDurations`
#'       (s), `PauseCount`, `PauseRate` (per second), `PauseDutyCycle` (proportion of
#'       time), `MeanPauseDuration`, and `PauseCount`, `PauseRate` and `PauseMean`
#'       followed by `100`, `250`, `500`, `1000` or `2000` for pauses of at least that
#'       many ms. `LongSilenceCount` counts silences of more than 3 frames; the original
#'       meant 3 seconds.}
#'     \item{Intensity}{`Intensity` (dB), `IntensityMean`, `IsegmentMeans` (dB, one per
#'       voiced stretch), `IntensitySegmentRange95percent` (dB), `IntensityVelocity`
#'       (dB/s) and `IntensityAccel` with the same summaries as for pitch, except
#'       skewness.}
#'     \item{Rhythm}{`ComplexityAllPauses`, `ComplexitySyllables` (`NaN` without
#'       syllables), `ComplexityPhrases`.}
#'     \item{Correlation}{`Corrf0Intensity` and `Corrf0IntensityPvalue`, between log F0
#'       and intensity in the louder half of the voiced frames.}
#'     \item{Composite}{`Dynamism`.}
#'     \item{Contours}{`vuv` (1 when voiced) and `sps` (1 in speech, 0 in pauses).}
#'     \item{With Drift data}{The pitch measures of the Drift contour, with the prefix
#'       `Drift`.}
#'     \item{With Gentle data}{`wpm` (words per minute), `Gentlesps`,
#'       `GentlespsCrop`, `GentleComplexityAllPauses`, and the pause measures from the
#'       gaps between words, with the prefix `Gentle`.}
#'   }
#' Accelerations are differences of velocity that are not divided by the frame period,
#' as in the original, so they are in octaves (or dB) per second per frame.
#' @references \insertAllCited{}
#' @seealso [voxit_files()] for recordings on disk.
#' @examples
#' # Three voiced stretches in 4 seconds
#' vuv <- numeric(800)
#' vuv[c(50:200, 260:300, 400:700)] <- 1
#' s <- list(
#'   samplingFrequency = 16000,
#'   f0_parameter = list(temporal_positions = (0:799) * 0.005),
#'   SAcC = list(f0 = vuv * (150 + 30 * sin(1:800 / 40)), vuv = vuv),
#'   spectrum_parameter = list(linPower = 0.1 + vuv * (2 + sin(1:800 / 25)))
#' )
#' a <- voxit_analysis(s)
#' a[c("f0Mean", "f0Entropy", "PauseCount", "Dynamism")]
#' @export
voxit_analysis <- function(s, lenient = FALSE) {
  if (!is.list(s) || !all(vapply(s[c("f0_parameter", "SAcC", "spectrum_parameter")], is.list, NA)))
    stop("`s` must be a list as returned by voxit_prep().", call. = FALSE)
  t <- s$f0_parameter$temporal_positions
  vuv <- s$SAcC$vuv
  lin_power <- s$spectrum_parameter$linPower
  if (length(t) < 2L || length(vuv) != length(t) || length(s$SAcC$f0) != length(t) || length(lin_power) != length(t))
    stop("`s` must be a list as returned by voxit_prep().", call. = FALSE)
  n <- length(t)
  ts <- t[2] - t[1]
  seconds <- t[n]
  a <- list(dminvoice = 0.1, dminpause = 0.1, dmaxpause = 3, pausethresh = 10)

  a <- c(a, pitch_measures(t, s$SAcC$f0, vuv, ts, a$dminvoice))
  if (!is.null(s$drift)) {
    d <- s$drift
    drift <- pitch_measures(d$tdrift, d$f0drift, d$vuvdrift, d$tdrift[2] - d$tdrift[1], a$dminvoice)
    a <- c(a, stats::setNames(drift, paste0("Drift", names(drift))))
  }

  # Pauses from intensity
  log_power <- 10 * log10(lin_power)
  quiet <- log_power < mquantile(log_power, 0.9) - a$pausethresh & vuv == 0
  p <- runs(quiet)
  if (!nrow(p) && !lenient)
    stop("No frame is quiet enough for a pause, which the original cannot handle. Try `lenient = TRUE`.", call. = FALSE)
  onset <- 1
  offset <- n
  if (nrow(p) && p[1, 1] == 1) {
    onset <- p[1, 2]
    p <- p[-1, , drop = FALSE]
    if (!nrow(p) && !lenient)
      stop("The only pause is at the start, which the original cannot handle. Try `lenient = TRUE`.", call. = FALSE)
  }
  if (nrow(p) && p[nrow(p), 2] == n) {
    offset <- p[nrow(p), 1]
    p <- p[-nrow(p), , drop = FALSE]
  }
  frames <- p[, 2] - p[, 1] + 1
  pauses <- p[frames >= a$dminpause / ts & frames <= a$dmaxpause / ts, , drop = FALSE]
  a$pausebounds <- pauses
  a <- c(a, pause_measures((pauses[, 2] - pauses[, 1] + 1) * ts, seconds))
  a$LongSilenceCount <- sum(frames > a$dmaxpause)   # frames compared with seconds, as in the original

  if (!is.null(s$gentle)) a <- c(a, gentle_measures(s$gentle, a$dminpause, a$dmaxpause))

  # Intensity, in voiced frames only
  voiced <- runs(vuv == 1)
  long <- voiced[voiced[, 2] - voiced[, 1] > mround(a$dminvoice / ts), , drop = FALSE]
  a$Intensity <- log_power
  a$IntensityMean <- 10^(mean(log_power[vuv > 0] / 10))
  level <- lapply(seq_len(nrow(long)), function(i) 10 * log10(lin_power[long[i, 1]:long[i, 2]] / a$IntensityMean))
  a$IsegmentMeans <- vapply(level, mean, 0)
  a$IntensitySegmentRange95percent <- mquantile(a$IsegmentMeans, 0.975) - mquantile(a$IsegmentMeans, 0.025)
  a <- c(a, change_measures(level, ts, "Intensity"))
  a$IntensitySkewnessVelocity <- NULL               # the original has this for pitch only

  # Rhythm
  sps <- numeric(n)
  sps[fill(cbind(c(onset, pauses[, 2] + 1), c(pauses[, 1] - 1, offset)))] <- 1
  a$ComplexityAllPauses <- lz_complexity(sps)
  limit <- 0.4 / ts
  syl <- voiced[voiced[, 2] - voiced[, 1] < limit, , drop = FALSE]
  if (nrow(syl) > 1) {                              # shorten long gaps to 400 ms
    gap <- syl[-1, 1] - syl[-nrow(syl), 2]
    syl <- syl - c(0, cumsum(ifelse(gap > limit, gap - mround(limit), 0)))
  }
  a$ComplexitySyllables <- NaN
  if (nrow(syl)) {
    rhythm <- numeric(max(syl))
    rhythm[fill(syl)] <- 1
    a$ComplexitySyllables <- lz_complexity(rhythm)
  }
  if (nrow(voiced) == 1 && !lenient)
    stop(single_stretch, call. = FALSE)
  phrase <- vuv
  short <- which(voiced[-1, 1] - voiced[-nrow(voiced), 2] < limit)
  phrase[fill(cbind(voiced[short, 2], voiced[short + 1, 1]))] <- 1
  a$ComplexityPhrases <- lz_complexity(phrase)

  # Pitch and intensity in the louder half of the voiced frames
  i <- which(vuv != 0)
  i <- i[log_power[i] > mquantile(log_power[i], 0.5)]
  r <- if (length(i) > 1) suppressWarnings(cor(log_power[i], log2(s$SAcC$f0[i]))) else NaN
  a$Corrf0Intensity <- r
  a$Corrf0IntensityPvalue <- if (length(i) > 2) 2 * pt(-abs(r) * sqrt((length(i) - 2) / (1 - r^2)), length(i) - 2) else NaN

  a$Dynamism <- a$f0MeanAbsVelocity * a$f0Entropy + (a$ComplexitySyllables + a$ComplexityPhrases) / 2 * 0.439
  a$vuv <- vuv
  a$sps <- sps
  a
}

#' Prosodic measures of recordings
#'
#' Give it a folder with recordings and get a table with one row for each and the 16 measures of Voxit
#' \insertCite{MacArthur2018}{voxitr}. With `output` it also writes the csv files that Voxit writes.
#'
#' All common formats work: wav, flac, aiff, ogg, mp3, m4a and mp4. Only the first channel is used.
#' Uncompressed files give the values of MATLAB; compressed ones may differ a little, because decoders do.
#'
#' A recording that cannot be analysed gives a row of missing values and a warning with the reason, and
#' the others go on. The most common reason is a single voiced stretch, as in a sustained vowel. Use
#' `lenient = TRUE` to get the measures that can be computed for those too.
#'
#' With `output`, recordings need different names, apart from the extension and upper or lower case, because the
#' csv files are named after them. The function stops before it computes anything if they do not.
#'
#' @section Data from Drift and Gentle:
#' Files next to a recording `name.wav` called `name.drift.csv` and `name.gentle.csv` are read too, and
#' problems in them are reported. They do not change the 16 measures; use [voxit_prep()] and [voxit_analysis()] to
#' get the measures based on them. The first has a header and the columns time and F0. The second has
#' no header and the columns word, aligned word, start and end.
#'
#' @param path A folder, whose recordings are all analysed, or the paths of recordings.
#' @param output Folder for the csv files that Voxit writes: `voxitResults_<folder>.csv` with
#'   the returned table, and `<recording>_DataArray.csv` with the time, the F0 and
#'   whether there is speech in each frame. `NULL` writes nothing.
#' @inheritParams voxit_analysis
#' @param cores Number of recordings to analyse at the same time. On Windows they are always
#'   analysed one by one.
#'
#' @returns A data frame with a row for each recording: `file` (the name, or the path if several
#'   recordings have the same name), `f0Mean`,
#'   `f0Range95percent`, `f0Entropy`, `f0MeanAbsVelocity`, `f0MeanAbsAccel`, `PauseCount`,
#'   `PauseRate`, `PauseDutyCycle`, `MeanPauseDuration`, `ComplexityAllPauses`,
#'   `ComplexitySyllables`, `ComplexityPhrases`, `IntensitySegmentRange95percent`,
#'   `IntensityMeanAbsVelocity`, `IntensityMeanAbsAccel` and `Dynamism`. See
#'   [voxit_analysis()] for how to read them.
#' @seealso `vignette("voxitr")` for a worked example.
#' @references \insertAllCited{}
#' @examples
#' # Three synthetic recordings: varied pitch, flat pitch and a sustained vowel
#' folder <- system.file("extdata", package = "voxitr")
#' m <- voxit_files(folder, output = tempdir(), lenient = TRUE)
#' m[c("file", "f0Mean", "f0Range95percent", "PauseCount", "Dynamism")]
#'
#' contour <- read.csv(file.path(tempdir(), "lively_DataArray.csv"))
#' head(contour)
#' @export
voxit_files <- function(path = ".", output = NULL, lenient = FALSE, cores = 1L) {
  folder <- if (length(path) == 1L && dir.exists(path)) path else dirname(path[1])
  if (length(path) == 1L && dir.exists(path))
    path <- list.files(path, "[.](wav|mp3|m4a|mp4|flac|ogg|aiff|aif|aifc)$", full.names = TRUE, ignore.case = TRUE)
  if (!length(path)) stop("No recordings found.", call. = FALSE)
  if (!all(file.exists(path))) stop("File not found: ", path[!file.exists(path)][1], call. = FALSE)
  if (!is.numeric(cores) || length(cores) != 1L || !is.finite(cores) || cores < 1 || cores != round(cores))
    stop("`cores` must be a single whole number above 0.", call. = FALSE)
  if (!is.null(output)) {
    if (!dir.exists(output)) stop("`output` must be an existing folder.", call. = FALSE)
    stem <- tolower(tools::file_path_sans_ext(basename(path)))   # many file systems ignore case
    same <- path[stem == stem[duplicated(stem)][1]]
    if (anyDuplicated(stem))
      stop("These recordings would write to the same _DataArray.csv: ", paste(same, collapse = ", "),
           ". Rename them, analyse them in separate calls with different `output`, or use `output = NULL`.", call. = FALSE)
  }
  if (.Platform$OS.type == "windows") cores <- 1L    # no forking there
  done <- if (cores > 1) {
    parallel::mclapply(path, measure_file, output, lenient, mc.cores = cores, mc.preschedule = FALSE)
  } else {
    lapply(path, measure_file, output, lenient)
  }
  rows <- lapply(seq_along(path), function(i) {
    d <- done[[i]]
    if (!is.list(d)) d <- list(measures = no_measures, warnings = "the process that analysed it ended unexpectedly.")
    for (w in d$warnings) warning(basename(path[i]), ": ", w, call. = FALSE)
    d$measures
  })
  file <- basename(path)
  same <- file %in% file[duplicated(file)]
  file[same] <- path[same]
  out <- data.frame(file = file, do.call(rbind, rows))
  if (!is.null(output))
    write.csv(out, file.path(output, paste0("voxitResults_", basename(normalizePath(folder)), ".csv")), row.names = FALSE)
  out
}

no_measures <- stats::setNames(rep(NA_real_, length(csv_measures)), csv_measures)

# The measures of one recording, and the messages of its warnings and of the error that stopped it
measure_file <- function(f, output, lenient) {
  notes <- character()
  measures <- tryCatch(withCallingHandlers({
    root <- tools::file_path_sans_ext(f)
    wav <- read_recording(f)
    drift <- paste0(root, ".drift.csv")
    drift <- if (file.exists(drift)) read.csv(drift)
    gentle <- paste0(root, ".gentle.csv")
    gentle <- if (file.exists(gentle))
      read.csv(gentle, header = FALSE, col.names = c("word", "aligned", "start", "end"))
    times <- check_input(wav$x, wav$fs, drift, gentle)
    # What SAcC finds decides whether voxit_analysis() will stop, so do not run WORLD in vain
    sacc <- rsacc::sacc(wav$x, wav$fs)
    stretches <- nrow(runs(sacc$f0 > 0))
    if (stretches == 0) stop(no_voicing, call. = FALSE)
    if (stretches == 1 && !lenient) stop(single_stretch, call. = FALSE)
    a <- voxit_analysis(prepare(wav$x, wav$fs, sacc, drift, times), lenient)
    if (!is.null(output))
      write.csv(data.frame(time_s = a$t, pitch_hz = a$f0, speech_no_speech = a$sps),
                file.path(output, paste0(basename(root), "_DataArray.csv")), row.names = FALSE, quote = FALSE)
    unlist(a[csv_measures])
  }, warning = function(w) {
    notes <<- c(notes, conditionMessage(w))
    invokeRestart("muffleWarning")
  }), error = function(e) {
    notes <<- c(notes, conditionMessage(e))
    no_measures
  })
  list(measures = measures, warnings = notes)
}

#' Lempel-Ziv complexity of a binary sequence
#'
#' Tells how irregular a sequence of zeros and ones is. The value is low when the sequence
#' repeats itself, and around 100 for long random sequences with as many ones as zeros. Voxit uses it for the
#' rhythm of pauses, syllables and phrases.
#'
#' Short sequences give higher values than long ones, so compare sequences of similar length.
#'
#' The value is `100 * count / (n / log2(n))`, where `n` is the length and `count` the number of components in
#' the exhaustive history of the sequence \insertCite{LempelZiv1976}{voxitr}.
#'
#' @param x Logical or numeric vector. Values other than 0 count as `TRUE`.
#'
#' @returns The normalised complexity, or `NaN` for fewer than 2 values.
#' @references \insertAllCited{}
#' @examples
#' lz_complexity(rep(c(0, 1), 500))       # regular
#' set.seed(1)
#' lz_complexity(runif(1000) < 0.5)       # random
#' @export
lz_complexity <- function(x) {
  if (!(is.numeric(x) || is.logical(x)) || anyNA(x))
    stop("`x` must be a logical or numeric vector without missing values.", call. = FALSE)
  n <- length(x)
  if (n < 2L) return(NaN)
  100 * (lz_count_cpp(x != 0) / (n / log2(n)))
}

# Helpers -----------------------------------------------------------------------------------------

# First channel, scaled to -1 to 1
read_recording <- function(file) {
  wav <- av::read_audio_bin(file)
  fs <- attr(wav, "sample_rate")
  channels <- attr(wav, "channels")
  attributes(wav) <- NULL
  if (channels > 1L) wav <- wav[seq.int(1L, length(wav), by = channels)]
  list(x = wav / 2^31, fs = fs)
}

mround <- function(x) sign(x) * floor(abs(x) + 0.5)                  # halves away from zero
mquantile <- function(x, p) if (length(x)) quantile(x, p, type = 5, names = FALSE, na.rm = TRUE) else NaN
msd <- function(x) if (length(x) > 1) sd(x) else if (length(x)) 0 else NaN
moment_ratio <- function(x, k) { d <- x - mean(x); mean(d^k) / mean(d^2)^(k / 2) }

# First and last index of each run of TRUE
runs <- function(x) {
  d <- diff(c(0L, as.integer(x), 0L))
  cbind(which(d == 1L), which(d == -1L) - 1L)
}

# All indices inside the bounds. Bounds that end before they start are empty.
fill <- function(b) {
  b <- b[b[, 1] <= b[, 2], , drop = FALSE]
  sequence(b[, 2] - b[, 1] + 1, b[, 1])
}

# F0 at the times `at`: the value at that very time, or else the mean of the neighbours if both are voiced
to_grid <- function(t, f0, at) {
  exact <- match(at, t)
  low <- findInterval(at, t)
  low[low == 0L] <- NA
  a <- f0[low]
  b <- f0[low + 1L]
  out <- ifelse(is.na(exact), ifelse(a > 0 & b > 0, (a + b) / 2, 0), f0[exact])
  out[is.na(out)] <- 0
  out
}

# Savitzky-Golay smoothing, degree 2 over 7 points, with the fitted parabola at the ends
sgolay <- local({
  v <- outer(-3:3, 0:2, `^`)
  hat <- v %*% solve(crossprod(v), t(v))
  function(y) {
    n <- length(y)
    if (n < 7L) stop("A voiced stretch is shorter than 7 frames.", call. = FALSE)
    c(hat[1:3, ] %*% y[1:7], stats::embed(y, 7) %*% hat[4, 7:1], hat[5:7, ] %*% y[(n - 6):n])
  }
})

# Velocity and acceleration within segments, and their summaries
change_measures <- function(segments, ts, prefix) {
  v <- as.numeric(unlist(lapply(segments, function(y) diff(y) / ts)))
  a <- as.numeric(unlist(lapply(segments, function(y) diff(diff(y)) / ts)))
  out <- list(Velocity = v, MeanVelocity = mean(v), MeanAbsVelocity = mean(abs(v)), SignMeanVelocity = sign(mean(v)),
              StdVelocity = msd(v), SkewnessVelocity = moment_ratio(v, 3),
              Accel = a, MeanAccel = mean(a), MeanAbsAccel = mean(abs(a)), SignMeanAccel = sign(mean(a)), StdAccel = msd(a))
  stats::setNames(out, paste0(prefix, names(out)))
}

pitch_measures <- function(t, f0, vuv, ts, min_voiced) {
  voiced <- runs(vuv == 1)
  if (!nrow(voiced)) stop(no_voicing, call. = FALSE)
  long <- voiced[voiced[, 2] - voiced[, 1] > mround(min_voiced / ts), , drop = FALSE]
  f0_mean <- 2^mean(log2(f0[vuv > 0]))
  octaves <- log2(f0) - log2(f0_mean)
  o <- octaves[vuv > 0]
  # Bins closed on the left, the last also on the right
  inside <- octaves[octaves >= -1 & octaves <= 1]
  p <- tabulate(findInterval(inside, -1 + 2 * (0:25) / 25, rightmost.closed = TRUE), 25) / length(inside)
  c(list(t = t, f0 = f0, f0Mean = f0_mean, f0Range = max(o) - min(o),
         f0Range95percent = mquantile(o, 0.975) - mquantile(o, 0.025), f0Kurtosis = moment_ratio(o, 4) - 3,
         f0Entropy = -sum(ifelse(p == 0, 0, p * log2(p)))),
    change_measures(lapply(seq_len(nrow(long)), function(i) sgolay(octaves[long[i, 1]:long[i, 2]])), ts, "f0"))
}

pause_measures <- function(d, seconds) {
  out <- list(PauseDurations = d, PauseCount = length(d), PauseRate = length(d) / seconds,
              PauseDutyCycle = sum(d) / seconds, MeanPauseDuration = mean(d))
  for (ms in c(100, 250, 500, 1000, 2000)) {
    k <- d >= ms / 1000
    out[[paste0("PauseCount", ms)]] <- sum(k)
    out[[paste0("PauseRate", ms)]] <- sum(k) / seconds
    out[[paste0("PauseMean", ms)]] <- mean(d[k])
  }
  out
}

gentle_measures <- function(g, min_pause, max_pause) {
  w <- g$Gtimes
  n <- nrow(w)
  seconds <- tail(w[!is.na(w[, 2]), 2], 1)
  gap <- w[-1, 1] - w[-n, 2]
  k <- which(gap >= min_pause & gap <= max_pause)
  sps <- rep(1, mround(seconds * g$fsG))
  sps[fill(cbind(mround(w[k, 2] * g$fsG) + 1, mround(w[k + 1, 1] * g$fsG) - 1))] <- 0
  first <- w[!is.na(w[, 1]), 1][1]
  crop <- sps[mround(first * g$fsG + 1):length(sps)]
  pauses <- pause_measures(gap[k], seconds)
  names(pauses) <- sub("^MeanPause", "GentleMeanPause", sub("^Pause", "GentlePause", names(pauses)))
  c(list(wpm = n / seconds * 60, Gentlesps = sps, GentlespsCrop = crop), pauses,
    list(GentleLongSilenceCount = sum(gap > max_pause, na.rm = TRUE), GentleComplexityAllPauses = lz_complexity(crop)))
}
