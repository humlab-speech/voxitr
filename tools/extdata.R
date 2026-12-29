# Makes the synthetic recordings in inst/extdata. Run from the package folder.
source("tests/testthat/helper-fixtures.R")
fs <- 8000
set.seed(1)
# Three phrases of syllables with gaps of about 60 ms, pauses in between
syllables <- c(6, 8, 5)
long <- runif(sum(syllables), 0.12, 0.26)
gap <- runif(sum(syllables), 0.05, 0.08)
gap[cumsum(syllables)] <- c(0.6, 0.35, 0.4)
move <- rnorm(sum(syllables))
loud <- 10^(rnorm(sum(syllables), 0, 3) / 20)
tone <- function(f0) rowSums(sapply(1:12, function(h) sin(2 * pi * h * cumsum(f0) / fs) * exp(-h / 4)))
speech <- function(scale) {
  x <- numeric(0.4 * fs)
  for (i in seq_along(long)) {
    u <- seq(0, 1, length.out = round(long[i] * fs))
    f0 <- 140 * 2^(scale * (0.35 * move[i] + 0.4 * sin(pi * u) * sign(move[i])))
    x <- c(x, loud[i] * pmin(1, 8 * u, 8 * (1 - u)) * tone(f0), numeric(round(gap[i] * fs)))
  }
  x
}
save <- function(x, name) write_wav(0.6 * x / max(abs(x)) + rnorm(length(x), 0, 2e-4), fs, file.path("inst/extdata", name))
save(speech(1), "lively.wav")
save(speech(0.15), "monotone.wav")
u <- seq(0, 1.5, 1 / fs)
save(c(numeric(0.2 * fs), pmin(1, 10 * u, 10 * (1.5 - u)) * tone(150 + 2 * sin(2 * pi * 5 * u)), numeric(0.2 * fs)), "vowel.wav")
