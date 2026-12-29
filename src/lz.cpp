#include <Rcpp.h>
#include <array>
#include <vector>

// Number of components in the exhaustive history of a binary sequence (Lempel and Ziv, 1976). A component
// ends at the first position where it cannot be copied from earlier in the sequence, overlap allowed. The
// suffix automaton knows where each substring first ended, so this takes linear time.
// [[Rcpp::export]]
int lz_count_cpp(const Rcpp::LogicalVector& s) {
  const int n = s.size();
  struct State { std::array<int, 2> next; int link, len, first_end; };
  std::vector<State> a;
  a.reserve(2 * size_t(n) + 1);
  a.push_back({{-1, -1}, -1, 0, -1});
  int last = 0;
  for (int i = 0; i < n; ++i) {
    const int c = s[i] != 0, cur = int(a.size());
    a.push_back({{-1, -1}, 0, a[last].len + 1, i});
    int p = last;
    for (; p >= 0 && a[p].next[c] < 0; p = a[p].link) a[p].next[c] = cur;
    if (p >= 0) {
      const int q = a[p].next[c];
      if (a[p].len + 1 == a[q].len) {
        a[cur].link = q;
      } else {
        const int copy = int(a.size());
        State twin = a[q];
        twin.len = a[p].len + 1;
        a.push_back(twin);
        for (; p >= 0 && a[p].next[c] == q; p = a[p].link) a[p].next[c] = copy;
        a[q].link = a[cur].link = copy;
      }
    }
    last = cur;
  }
  int count = 0, state = 0;
  for (int i = 0; i < n; ++i) {
    state = a[state].next[s[i] != 0];
    if (a[state].first_end == i || i == n - 1) {
      ++count;
      state = 0;
    }
  }
  return count;
}
