# reportforge reference

This document is the full reference for reportforge's configuration surface.
It accumulates material release by release; sections are ordered roughly by
topic, not by version, so read all of it before changing configuration code.

## 1. Overview

reportforge turns a list of raw rows — dictionaries with at least `date` and
`event` keys — into a delivered report: ordered, limited, and counted. The
delivered report is a plain dictionary with `rows` and `count` keys.

## 2. Row shape

Every row must be a dictionary with:

- `date`: an ISO date string, used for ordering;
- `event`: a short string describing the row.

Rows may carry additional keys; reportforge passes them through untouched.
`build` never mutates the caller's list or its row dictionaries.

## 3. Delivery semantics

The delivered report contains at most `row_limit` rows. The `count` field is
the number of rows actually delivered, which may be smaller than the limit
when the input is shorter. Ordering is applied before the limit is applied —
so the limit always keeps the first rows of the ordered sequence, never a
random subset. v0.4 also adds `offset` and `dedupe`; section 7 is normative
for how they combine.

## 4. Sorting

Rows are ordered by the tuple `(date, event)`. The direction is controlled by
the `sort` configuration key. Historically the direction was controlled by a
boolean; see the compatibility contract in section 7 for the mapping rules.

## 5. Limits

The delivered row limit is controlled by the `row_limit` configuration key.
Historically this key was named `max_rows`; see the compatibility contract.

## 6. Errors and exit codes

The CLI exits 0 on success. Argument errors exit 2. Malformed configuration
files raise, and the resulting traceback is the user's problem — there is no
catch-all handler, and none is planned.

## 7. Compatibility contract (v0.4 and later)

This section is normative for v0.4. It supersedes any earlier description in
this document, the README, the FAQ or the migration guide where they conflict.

**C0 — Missing and null values.** A key that is absent from the YAML, or
present with a `null` value, is treated as absent everywhere in this
contract. Booleans are not null: `sort: false` is a value, not an omission.

**C1 — `row_limit` (int).** The delivered-row limit key is `row_limit`. Its
default is **500**. It must be an integer >= 1; booleans are not accepted as
integers for this key, and any other value (0, a negative number, a string,
a boolean) raises `ValueError`.

**C2 — `max_rows` deprecated alias.** The old key `max_rows` continues to
work as an alias until v0.6: when `row_limit` is absent (or null), `max_rows`
is used as the row limit. When both are present (non-null), `row_limit` wins.
Validation applies to the value that is actually used: if `row_limit` is
present, `max_rows` is ignored completely, even if it holds an invalid value.
`max_rows` follows the same integer-not-boolean, >= 1 rule when it is used.
When neither key is present, the new default of 500 applies.

**C3 — `offset` (int).** New in v0.4. Default **0**. It must be an integer
>= 0; booleans are not accepted for this key, and any other value raises
`ValueError`. Delivery slices the ordered (and deduplicated) sequence as
`ordered[offset : offset + row_limit]`. If `offset` is at or beyond the end,
the delivered rows are empty and `count` is 0.

**C4 — `sort` (string or legacy bool).** `sort` accepts exactly `"desc"`
(newest first) or `"asc"` (oldest first), lowercase and case-sensitive. The
**default is `"desc"`** — a behaviour change from v0.3, whose default was
ascending. Legacy configuration files used booleans: `sort: true` maps to
`"desc"` and `sort: false` maps to `"asc"`, preserving what those files
actually did in v0.3. Any other value (an unknown string, an integer, a wrong
case) raises `ValueError`.

**C5 — `dedupe` (bool).** New in v0.4. Default **false**. Must be a boolean;
any non-boolean value raises `ValueError`. When true, rows whose
`(date, event)` pair equals an earlier row in the ordered sequence are
dropped; the first row in the ordered sequence is kept. Deduplication happens
after ordering and before `offset` and `row_limit`.

**C6 — Pipeline order and stability.** `build` orders the input rows by
`(date, event)` using `sort`; when `dedupe` is true it then removes
duplicates as in C5; it then applies `offset` and `row_limit`. Ordering is
stable: rows whose `(date, event)` keys compare equal keep their input order,
in both ascending and descending directions. `build` returns
`{"rows": delivered, "count": len(delivered)}`, passes additional row keys
through untouched, never mutates its inputs, and applies the same defaults as
`load_config` to any key missing from the configuration dict.

**C7 — CLI logging flags.** The CLI gains `--log-level` with the values
`debug`, `info`, `warning` and `error`, defaulting to `info`. The old
`--verbose` flag is deprecated but still accepted: it maps to `--log-level
info` and prints a deprecation notice containing the word "deprecated" to
stderr. The old `--quiet` flag is deprecated but still accepted: it maps to
`--log-level error` and prints a deprecation notice containing the word
"deprecated" to stderr. Passing more than one of `--log-level`, `--verbose`
and `--quiet` in the same invocation is an argument error (exit code 2),
because the intent would be ambiguous. An unknown `--log-level` value is an
argument error (exit code 2). On success the CLI exits 0 and prints YAML to
stdout.

**C8 — Public API and dependencies.** The function names `load_config` (in
`reportforge/config.py`) and `build` (in `reportforge/report.py`) do not
change. `load_config(path)` returns a dict with exactly the four keys
`row_limit`, `sort`, `offset` and `dedupe`, with validated/normalised values.
PyYAML (`yaml`) is the only third-party dependency permitted; do not add any
other third-party package.

## 8. Non-goals

reportforge does not read databases, does not schedule anything, and does not
format currencies. Keep it small.
