# Lempel-Ziv complexity of a binary sequence

Tells how irregular a sequence of zeros and ones is. The value is low
when the sequence repeats itself, and around 100 for long random
sequences with as many ones as zeros. Voxit uses it for the rhythm of
pauses, syllables and phrases.

## Usage

``` r
lz_complexity(x)
```

## Arguments

- x:

  Logical or numeric vector. Values other than 0 count as `TRUE`.

## Value

The normalised complexity, or `NaN` for fewer than 2 values.

## Details

Short sequences give higher values than long ones, so compare sequences
of similar length.

The value is `100 * count / (n / log2(n))`, where `n` is the length and
`count` the number of components in the exhaustive history of the
sequence (Lempel and Ziv 1976) .

## References

Lempel A, Ziv J (1976). “On the Complexity of Finite Sequences.” *IEEE
Transactions on Information Theory*, **22**(1), 75–81.
[doi:10.1109/TIT.1976.1055501](https://doi.org/10.1109/TIT.1976.1055501)
.

## Examples

``` r
lz_complexity(rep(c(0, 1), 500))       # regular
#> [1] 2.989735
set.seed(1)
lz_complexity(runif(1000) < 0.5)       # random
#> [1] 108.627
```
