as_input <- function(m) {
  s <- list(samplingFrequency = m$in_fs, f0_parameter = list(temporal_positions = m$in_t),
            SAcC = list(f0 = m$in_f0, vuv = m$in_vuv), spectrum_parameter = list(linPower = m$in_linPower))
  if (!is.null(m$in_tdrift))
    s$drift <- list(tdrift = m$in_tdrift, f0drift = m$in_f0drift, vuvdrift = as.numeric(m$in_f0drift > 0))
  if (!is.null(m$in_Gtimes)) s$gentle <- list(Gtimes = m$in_Gtimes, fsG = 100)
  s
}

expect_analysis <- function(a, m) {
  out <- m[startsWith(names(m), "out_")]
  names(out) <- sub("out_", "", names(out))
  expect_setequal(names(a), names(out))
  for (n in names(out)) {
    if (grepl("Count|bounds|^vuv$|sps", n)) expect_equal(as.vector(a[[n]]), as.vector(out[[n]]), tolerance = 0, label = n)
    # Differences between frames divided by 5 ms cross zero, so their error is judged on the scale of their peak
    else if (grepl("(Velocity|Accel)$", n) && length(out[[n]]) > 1)
      expect_parity(a[[n]], out[[n]], abs = 1e-12 * max(abs(out[[n]])), label = n)
    else expect_parity(a[[n]], out[[n]], label = n)
  }
}

for (case in c("addf8", "arctic_a0007", "addf8x6", "made1", "made2", "made3", "made4"))
  test_that(paste("the analysis step equals MATLAB:", case), {
    m <- fixture(case)
    expect_analysis(voxit_analysis(as_input(m)), m)
  })

for (case in c("addf8", "arctic_a0007", "addf8x6"))
  test_that(paste("both steps from the signal equal MATLAB:", case), {
    m <- fixture(case)
    drift <- gentle <- NULL
    if (case == "arctic_a0007") {
      drift <- read.csv(test_path("fixtures", "arctic_a0007.drift.csv"))
      gentle <- read.csv(test_path("fixtures", "arctic_a0007.gentle.csv"), header = FALSE,
                         col.names = c("word", "aligned", "start", "end"))
    }
    s <- voxit_prep(m$x, m$in_fs, drift, gentle)
    expect_identical(s$f0_parameter$temporal_positions, m$in_t)
    expect_identical(s$SAcC$f0, m$in_f0)
    expect_identical(s$SAcC$vuv, m$in_vuv)
    expect_parity(s$spectrum_parameter$linPower, m$in_linPower)
    if (!is.null(drift)) {
      expect_identical(s$drift$f0drift, m$in_f0drift)
      expect_identical(s$drift$f0interp, m$in_f0interp)
      expect_identical(s$drift$vuvinterp, m$in_vuvinterp)
      expect_equal(s$gentle$Gtimes, m$in_Gtimes, tolerance = 0)
      expect_identical(nrow(s$gentle$Gtimes), as.integer(m$in_Gwords))
    }
    expect_analysis(voxit_analysis(s), m)
  })

for (f in c("a1.wav", "a2.flac", "a4.aiff", "a32b.wav", "a64b.wav"))
  test_that(paste("the contours of the superassp sample equal MATLAB:", f), {
    m <- fixture(paste0("sample_", sub(".", "_", f, fixed = TRUE)))
    wav <- voxitr:::read_recording(sample_file(f))
    expect_identical(wav$fs, as.integer(m$fs))
    expect_parity(wav$x[seq(1, length(wav$x), 50)], m$x)
    s <- voxit_prep(wav$x, wav$fs)
    expect_identical(s$SAcC$f0, m$f0)
    expect_parity(s$f0_parameter$f0, m$world_f0)
    expect_parity(s$spectrum_parameter$linPower, m$linPower)
    if (!m$analysed) expect_error(voxit_analysis(s))
    expect_true(is.finite(voxit_analysis(s, lenient = TRUE)$f0Mean))
  })

test_that("voxit_files() writes the same tables as MATLAB", {
  d <- new_dir()
  f <- file.path(d, "arctic_a0007.wav")
  m <- fixture("arctic_a0007")
  write_wav(m$x, m$in_fs, f)
  file.copy(test_path("fixtures", c("arctic_a0007.drift.csv", "arctic_a0007.gentle.csv")), d)
  r <- voxit_files(d, output = d)
  m <- read.csv(test_path("fixtures", "voxitResults__work.csv"))
  expect_identical(names(r), names(m))
  m <- m[m$file == "arctic_a0007_Vobj.mat", ]
  for (n in names(m)[-1]) expect_parity(r[[n]], m[[n]], rel = 1e-10, abs = 1e-12, label = n)
  expect_equal(read.csv(file.path(d, "arctic_a0007_DataArray.csv")),
               read.csv(test_path("fixtures", "arctic_a0007_DataArray.csv")), tolerance = 1e-14)
  expect_true(file.exists(file.path(d, paste0("voxitResults_", basename(d), ".csv"))))
})

test_that("a file that cannot be analysed does not stop the others", {
  d <- new_dir()
  file.copy(sample_file("a1.wav"), d)
  m <- fixture("arctic_a0007")
  write_wav(m$x, m$in_fs, file.path(d, "arctic_a0007.wav"))
  expect_warning(r <- voxit_files(d), "a1.wav: ")
  expect_identical(is.na(r$Dynamism), c(TRUE, FALSE))
  expect_false(anyNA(voxit_files(file.path(d, "a1.wav"), lenient = TRUE)$f0Mean))
})

test_that("recordings that MATLAB cannot handle stop, unless lenient", {
  s <- as_input(fixture("made2"))
  s$SAcC$vuv <- replace(numeric(1200), 200:900, 1)
  s$SAcC$f0 <- 150 * s$SAcC$vuv
  expect_error(voxit_analysis(s), "single voiced stretch")
  expect_equal(voxit_analysis(s, lenient = TRUE)$ComplexityPhrases, lz_complexity(s$SAcC$vuv))
  s$spectrum_parameter$linPower <- rep(1, 1200)
  expect_error(voxit_analysis(s), "quiet enough")
  expect_identical(voxit_analysis(s, lenient = TRUE)$PauseCount, 0L)
  s$SAcC$vuv[] <- 0
  expect_error(voxit_analysis(s, lenient = TRUE), "No voiced frames")
})

test_that("lz_complexity() follows the definition", {
  # A component ends where it is no longer found earlier in the sequence
  count <- function(s) {
    s <- paste(as.integer(s), collapse = "")
    n <- nchar(s); k <- 0; from <- 1
    for (to in seq_len(n))
      if (to == n || !grepl(substr(s, from, to), substr(s, 1, to - 1), fixed = TRUE)) { k <- k + 1; from <- to + 1 }
    k
  }
  set.seed(1)
  for (n in c(2:12, 50, 333)) for (p in c(0, 0.03, 0.5, 1)) {
    s <- runif(n) < p
    expect_equal(lz_complexity(s), 100 * count(s) * log2(n) / n)
  }
  expect_identical(lz_complexity(1), NaN)
  expect_error(lz_complexity(c(1, NA)), "missing")
})
