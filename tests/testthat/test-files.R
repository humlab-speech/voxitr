save_fixture <- function(name, file) {
  m <- fixture(name)
  write_wav(m$x, m$in_fs, file)
}
hum <- function(seconds, fs = 8000) rowSums(sapply(1:10, function(h) sin(2 * pi * 150 * h * seq(0, seconds, 1 / fs)) / h)) / 10

# Fails the test if the slow part of the analysis starts
no_world <- function(env = parent.frame())
  local_mocked_bindings(prepare = function(...) stop("WORLD was started"), .env = env)

test_that("voxit_prep() checks its input before it computes", {
  local_mocked_bindings(sacc = function(...) stop("SAcC was started"), .package = "rsacc")
  x <- sin(1:8000 / 9)
  expect_error(voxit_prep(c(x, NA), 8000), "`x` must be")
  expect_error(voxit_prep(cbind(x, x), 8000), "one channel")
  expect_error(voxit_prep(x, 8000.5), "`fs` must be a single whole number")
  expect_error(voxit_prep(x, 8000, drift = list(1)), "`drift` must be")
  expect_error(voxit_prep(x, 8000, gentle = data.frame(a = 1)), "`gentle` must be")
  expect_error(voxit_prep(x, 8000, gentle = data.frame(start = 0.123, end = 0.2)), "multiples of 10 ms")
  expect_error(voxit_prep(x, 8000), "SAcC was started")
})

test_that("voxit_analysis() explains unusable input", {
  for (s in list(1:3, "a", NULL, list(), list(SAcC = 1, f0_parameter = 2, spectrum_parameter = 3)))
    expect_error(voxit_analysis(s), "as returned by voxit_prep")
})

test_that("recordings that cannot be analysed fail before the slow step", {
  d <- new_dir()
  write_wav(hum(1), 8000, file.path(d, "vowel.wav"))
  write_wav(numeric(8000), 8000, file.path(d, "silence.wav"))
  no_world()
  expect_warning(r <- voxit_files(file.path(d, "vowel.wav")), "vowel.wav: .*single voiced stretch")
  expect_true(all(is.na(r[-1])))
  expect_warning(voxit_files(file.path(d, "silence.wav"), lenient = TRUE), "silence.wav: No voiced frames")
  expect_warning(voxit_files(file.path(d, "vowel.wav"), lenient = TRUE), "WORLD was started")
})

test_that("recordings never overwrite each other's contours", {
  d <- new_dir()
  dir.create(file.path(d, "b"))
  f <- file.path(d, c("s1.wav", "b/s1.wav"))
  save_fixture("arctic_a0007", f[1])
  save_fixture("addf8", f[2])
  file.copy(f[2], file.path(d, "S1.aiff"))
  local({
    no_world()
    expect_error(voxit_files(f, output = d), "same _DataArray.csv: .*b/s1.wav")
    expect_error(voxit_files(d, output = d), "same _DataArray.csv")   # s1.wav and S1.aiff
  })
  expect_length(list.files(d, "csv$"), 0)
  r <- voxit_files(f)
  expect_identical(r$file, f)
  expect_false(r$f0Mean[1] == r$f0Mean[2])
})

test_that("several cores give the same table, order and warnings", {
  skip_on_os("windows")
  d <- new_dir()
  save_fixture("addf8x6", file.path(d, "1.wav"))
  write_wav(hum(1), 8000, file.path(d, "2.wav"))
  save_fixture("arctic_a0007", file.path(d, "3.wav"))
  writeLines("not audio", file.path(d, "4.wav"))
  get <- function(cores) {
    w <- character()
    r <- withCallingHandlers(voxit_files(d, output = d, cores = cores), warning = function(e) {
      w <<- c(w, conditionMessage(e))
      invokeRestart("muffleWarning")
    })
    list(r, w)
  }
  one <- get(1)
  expect_identical(one[[1]]$file, paste0(1:4, ".wav"))
  expect_identical(is.na(one[[1]]$Dynamism), c(FALSE, TRUE, FALSE, TRUE))
  expect_match(one[[2]][1], "^2.wav: ")
  expect_match(one[[2]][length(one[[2]])], "^4.wav: ")
  expect_identical(get(2), one)
  expect_true(all(file.exists(file.path(d, c("1_DataArray.csv", "3_DataArray.csv")))))
  for (bad in list(0, 1.5, NA, "2", 1:2)) expect_error(voxit_files(d, cores = bad), "`cores` must be")
})
