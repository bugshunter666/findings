# findings

[![test](https://github.com/bugshunter666/findings/actions/workflows/test.yml/badge.svg)](https://github.com/bugshunter666/findings/actions/workflows/test.yml)

A small archive of contract vulnerabilities I have found, each with a
reproduction you can run.

Every entry is one directory: a write-up, the smallest model that shows the
flaw, the fixed version, and a test that fails on one and passes on the other.
The models are written for this repository; they are not the target's code.

```bash
git clone https://github.com/bugshunter666/findings
cd findings
forge test -vv
```

## Entries

| # | Finding | Class | Status |
|---|---|---|---|
| [001](findings/001-signature-replay-without-nonce/) | A signed write with no nonce can be replayed, rolling a fragment back | signature replay | reported, acknowledged, fix described |

## What goes in here, and what does not

- **In:** findings that have been delivered to the owner. A report that is still
  private stays private, however good it is.
- **In:** findings whose owner has acknowledged them, or that were filed in a
  public tracker, once the write-up cannot make the problem worse.
- **Out:** anything against a live system that its owner has not seen.
- **Out:** client work, customer names, credentials, and any detail that would
  identify a private engagement.
- **Out:** a finding without a reproduction, unless it genuinely cannot be
  reproduced, in which case the entry says so at the top.

A negative result belongs here too. "I looked, the economics do not hold, here
is the arithmetic" is worth more than a silent file, and it is the reason some
of these entries end with a paragraph explaining what I expected to find and did
not.

## Why reproduce instead of just describing

A description of a bug is an opinion until someone can run it. The test is the
part that survives review: it shows the exact call sequence, it fails on the
flawed model, and it passes on the fixed one. If a reader disagrees with my
analysis, they can change one line and see what happens.

## License

MIT
