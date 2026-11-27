-- verifier-pack-cost: cost of verifying an email list from the published credit packs of two verifiers.
-- Prices are copied from the comparison page, read 25 Oct 2026 (USD). Check the vendors' own pricing before you buy.
local M = {}

M.PRICES_DATE = "25 Oct 2026"
M.PAGE = "https://www.onegtmlab.dev/tool-directory/compare/bouncer-vs-neverbounce"

-- packs are {credits, price in USD}
M.vendors = {
  bouncer = {
    name = "Bouncer",
    free_credits = 100,
    packs = { {1000, 8}, {5000, 35}, {10000, 60}, {50000, 250}, {100000, 400}, {250000, 750}, {500000, 1250}, {1000000, 2000} },
    max_published = 1000000, -- above this the page says contact sales
    charges = { duplicates = false, unknown = false, bad_syntax = true },
    note = "Credits never expire. Duplicates and unknown results are not charged.",
  },
  neverbounce = {
    name = "NeverBounce",
    free_credits = 10,
    packs = { {1000, 8}, {5000, 40}, {10000, 50}, {25000, 125}, {50000, 250}, {100000, 400}, {250000, 750},
              {500000, 1500}, {1000000, 2500}, {2000000, 4000} },
    max_published = 2000000,
    charges = { duplicates = false, unknown = true, bad_syntax = false },
    growth = { monthly = 49, max_emails = 10000 },
    note = "Pay-as-you-go credits expire 12 months after purchase. Duplicates and bad-syntax addresses are not charged; the page does not say unknown results are free, so they are counted as billable here.",
  },
}

local function ceil_div(a, b) return math.floor((a + b - 1) / b) end

-- cheapest set of packs that covers at least n credits (unbounded cover, steps of 1,000 credits)
function M.cheapest_cover(packs, n)
  if n <= 0 then return { cost = 0, credits = 0, used = {} } end
  local unit = 1000
  local k = ceil_div(n, unit)
  local dp, pick = { [0] = 0 }, {}
  for j = 1, k do
    local best, bi
    for i, p in ipairs(packs) do
      local s = p[1] // unit
      local prev = j - s
      if prev < 0 then prev = 0 end
      local c = p[2] + dp[prev]
      if not best or c < best then best, bi = c, i end
    end
    dp[j], pick[j] = best, bi
  end
  local used, credits, j = {}, 0, k
  while j > 0 do
    local p = packs[pick[j]]
    used[p[1]] = (used[p[1]] or 0) + 1
    credits = credits + p[1]
    j = j - p[1] // unit
    if j < 0 then j = 0 end
  end
  return { cost = dp[k], credits = credits, used = used }
end

-- billable credits for a list, given the counts of rows that a vendor does not charge for
function M.billable(vendor, list, dup, unknown, bad_syntax, use_free)
  local n = list
  if not vendor.charges.duplicates then n = n - dup end
  if not vendor.charges.unknown then n = n - unknown end
  if not vendor.charges.bad_syntax then n = n - bad_syntax end
  if use_free then n = n - vendor.free_credits end
  if n < 0 then n = 0 end
  return n
end

function M.quote(key, list, dup, unknown, bad_syntax, use_free)
  local v = M.vendors[key]
  local need = M.billable(v, list, dup or 0, unknown or 0, bad_syntax or 0, use_free)
  local c = M.cheapest_cover(v.packs, need)
  local q = { vendor = v.name, key = key, billable = need, cost = c.cost, bought = c.credits,
              spare = c.credits - need, used = c.used, beyond_published = need > v.max_published }
  if v.growth and need <= v.growth.max_emails and need > 0 then q.growth = v.growth.monthly end
  return q
end

function M.fmt_int(n)
  local s = tostring(math.floor(n))
  local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  return (out:gsub("^,", ""))
end

function M.describe_used(used)
  local sizes = {}
  for s in pairs(used) do sizes[#sizes + 1] = s end
  table.sort(sizes)
  local parts = {}
  for _, s in ipairs(sizes) do parts[#parts + 1] = used[s] .. " x " .. M.fmt_int(s) end
  return #parts > 0 and table.concat(parts, " + ") or "none"
end

function M.report(list, dup, unknown, bad_syntax, use_free)
  local out = {}
  local function p(s) out[#out + 1] = s end
  p(("List of %s emails: %s duplicates, %s unknown results, %s bad-syntax addresses (your estimates)")
    :format(M.fmt_int(list), M.fmt_int(dup), M.fmt_int(unknown), M.fmt_int(bad_syntax)))
  p(("Prices as shown on the comparison page, read %s (USD)."):format(M.PRICES_DATE))
  for _, key in ipairs({ "bouncer", "neverbounce" }) do
    local q = M.quote(key, list, dup, unknown, bad_syntax, use_free)
    p("")
    p(q.vendor)
    p(("  billable credits : %s"):format(M.fmt_int(q.billable)))
    p(("  cheapest packs   : %s = %s credits for $%s"):format(M.describe_used(q.used), M.fmt_int(q.bought), M.fmt_int(q.cost)))
    if q.billable > 0 then p(("  cost per credit  : $%.4f"):format(q.cost / q.billable)) end
    p(("  spare credits    : %s"):format(M.fmt_int(q.spare)))
    if q.growth then p(("  monthly plan     : Growth $%d a month covers up to %s emails a month"):format(q.growth, M.fmt_int(M.vendors[key].growth.max_emails))) end
    if q.beyond_published then p("  note             : above the largest published pack; this is pack arithmetic, not a quote. Ask the vendor.") end
    p("  terms            : " .. M.vendors[key].note)
  end
  local a = M.quote("bouncer", list, dup, unknown, bad_syntax, use_free)
  local b = M.quote("neverbounce", list, dup, unknown, bad_syntax, use_free)
  p("")
  if a.cost == b.cost then p(("Same pack cost for this list: $%s."):format(M.fmt_int(a.cost)))
  elseif a.cost < b.cost then p(("Cheaper on packs for this list: Bouncer, by $%s."):format(M.fmt_int(b.cost - a.cost)))
  else p(("Cheaper on packs for this list: NeverBounce, by $%s."):format(M.fmt_int(a.cost - b.cost))) end
  p("Price is one input. Expiry, MCP availability, SDKs and plans are on the page: " .. M.PAGE)
  return table.concat(out, "\n")
end

return M
