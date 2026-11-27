# verifier-pack-cost

A small Lua command-line calculator for the question behind the comparison
[Bouncer vs NeverBounce: Email Verification API Compared](https://www.onegtmlab.dev/tool-directory/compare/bouncer-vs-neverbounce):
what does it cost to verify my list from each vendor's published credit packs?

It uses only the pack prices and billing rules that page states, **read 25 Oct 2026 (USD)**. Vendors change prices, so check
their own pricing before you buy. Lua 5.3 or later, no dependencies.

## What it does

The page lists one-off credit packs for both vendors and says which rows each one does not charge for:

- Bouncer: credits never expire; duplicates and unknown results are not charged.
- NeverBounce: pay-as-you-go credits expire after 12 months; duplicates and bad-syntax addresses are not charged (the page does
  not say unknown results are free, so the tool counts them as billable); a Growth plan is $49 a month for up to 10,000 emails.

Given a list size and your estimate of duplicates, unknown results and bad-syntax addresses, the tool works out the billable
credits for each vendor and the cheapest combination of published packs that covers them.

```bash
lua bin/verifier-pack-cost cost --list 25000 --duplicates 1200 --unknown 900 --bad-syntax 400
lua bin/verifier-pack-cost cost --list 10000 --free          # subtract the free signup credits
lua bin/verifier-pack-cost lists examples/lists.csv           # several lists side by side
lua bin/verifier-pack-cost packs                              # print the pack tables
```

Above the largest published pack the figure is pack arithmetic, not a quote, and the tool says so.

## Test

```bash
lua tests/run.lua
```

The tests check every price the page states (for example 10,000 credits: $60 Bouncer, $50 NeverBounce; 1,000,000: $2,000 and
$2,500) and the billing rules. All list sizes and counts in `examples/` are made up. Price is one input among several; expiry,
MCP servers, SDKs and plans are covered on the page. MIT licensed.
