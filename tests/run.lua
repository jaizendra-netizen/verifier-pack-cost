package.path = "./src/?.lua;" .. package.path
local vpc = require("vpc")
local n, fails = 0, 0
local function eq(a, b, msg) n = n + 1; if a ~= b then fails = fails + 1; print("FAIL " .. msg .. ": got " .. tostring(a) .. " expected " .. tostring(b)) end end

local function cost(key, credits) return vpc.cheapest_cover(vpc.vendors[key].packs, credits).cost end
-- figures stated on the comparison page
eq(cost("bouncer", 1000), 8, "bouncer 1,000")
eq(cost("neverbounce", 1000), 8, "neverbounce 1,000")
eq(cost("bouncer", 10000), 60, "bouncer 10,000")
eq(cost("neverbounce", 10000), 50, "neverbounce 10,000")
eq(cost("bouncer", 100000), 400, "bouncer 100,000")
eq(cost("neverbounce", 100000), 400, "neverbounce 100,000")
eq(cost("bouncer", 1000000), 2000, "bouncer 1,000,000")
eq(cost("neverbounce", 1000000), 2500, "neverbounce 1,000,000")
eq(cost("neverbounce", 2000000), 4000, "neverbounce 2,000,000")
-- cover logic
eq(cost("bouncer", 0), 0, "zero")
eq(cost("bouncer", 1), 8, "one credit rounds up to a pack")
eq(cost("bouncer", 25000), 155, "bouncer 25,000 = 2 x 10,000 + 5,000")
eq(cost("neverbounce", 25000), 125, "neverbounce 25,000 pack")
eq(vpc.cheapest_cover(vpc.vendors.bouncer.packs, 25000).credits, 25000, "exact cover")
-- billable rules
local b, nb = vpc.vendors.bouncer, vpc.vendors.neverbounce
eq(vpc.billable(b, 10000, 400, 300, 120, false), 9300, "bouncer skips dups and unknown, bills bad syntax")
eq(vpc.billable(nb, 10000, 400, 300, 120, false), 9480, "neverbounce skips dups and bad syntax, bills unknown")
eq(vpc.billable(b, 100, 0, 0, 0, true), 0, "free credits cover a tiny list")
eq(vpc.billable(nb, 10000, 0, 0, 0, true), 9990, "neverbounce free credits")
-- growth plan only when the list fits in one month
eq(vpc.quote("neverbounce", 9000, 0, 0, 0).growth, 49, "growth offered at 9,000")
eq(vpc.quote("neverbounce", 20000, 0, 0, 0).growth, nil, "growth not offered at 20,000")
eq(vpc.quote("bouncer", 3000000, 0, 0, 0).beyond_published, true, "bouncer beyond published packs")
eq(vpc.fmt_int(1234567), "1,234,567", "fmt_int")
print(("%d checks, %d failed"):format(n, fails))
os.exit(fails == 0 and 0 or 1)
