fixture <- function(name) readRDS(test_path("fixtures", paste0(name, ".rds")))

# Equal to the MATLAB result within `rel` of its value, or within `abs`
expect_parity <- function(object, expected, rel = 1e-10, abs = 1e-12, label = deparse(substitute(object))) {
  o <- as.vector(object)
  e <- as.vector(expected)
  if (!length(e)) return(expect_length(o, 0))
  expect_identical(length(o), length(e), label = paste("length of", label))
  special <- !is.finite(e)
  expect_identical(o[special] + 0, e[special] + 0, label = paste("non-finite values of", label))
  if (all(special)) return(invisible(object))
  worst <- max(0, (base::abs(o - e) - pmax(abs, rel * base::abs(e)))[!special])
  expect(worst <= 0, sprintf("%s differs from MATLAB by up to %g (limit: relative %g, absolute %g).",
                             label, max(base::abs(o - e)[!special]), rel, abs))
  invisible(object)
}

# A sample file of superassp
sample_file <- function(name) {
  f <- system.file("samples", package = "superassp")
  f <- list.files(f, paste0("^", name, "$"), recursive = TRUE, full.names = TRUE)
  if (!length(f)) testthat::skip(paste("superassp sample", name, "not available"))
  f[1]
}

new_dir <- function() { d <- tempfile("voxit"); dir.create(d); d }

# A 16-bit mono wav file
write_wav <- function(x, fs, file) {
  con <- file(file, "wb")
  on.exit(close(con))
  int <- function(v, size) writeBin(as.integer(v), con, size = size, endian = "little")
  writeChar("RIFF", con, eos = NULL); int(36 + 2 * length(x), 4); writeChar("WAVEfmt ", con, eos = NULL)
  int(16, 4); int(c(1, 1), 2); int(c(fs, 2 * fs), 4); int(c(2, 16), 2)
  writeChar("data", con, eos = NULL); int(2 * length(x), 4); int(round(x * 32768), 2)
}
