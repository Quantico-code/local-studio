# reportforge FAQ

**Does reportforge support JSON input?**
Not yet. YAML and inline dictionaries are supported.

**Can I sort by a key other than `date`?**
Not yet. Ordering is by `(date, event)`.

**Is there a row limit by default?**
Yes. See the documentation on delivery limits — the number has changed
between releases, so check the reference for the release you are running.

**Why is my old configuration file still working?**
Backwards compatibility is deliberate. Deprecated keys and values are
supported through an announced transition window; check the migration guide
for what is scheduled to be removed.

**What does a `null` value in a configuration file mean?**
A key set to `null` is treated exactly as if the key were absent. See the
compatibility contract in `docs/reference.md`.

**Does the CLI have a quiet mode?**
The CLI has a `--log-level` option. The historical `--quiet` and `--verbose`
flags are deprecated; check the reference for their mappings and conflicts.

**Is reportforge thread-safe?**
`build` is a pure function over its inputs and is safe to call concurrently.
`load_config` only reads files.
