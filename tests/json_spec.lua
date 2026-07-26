package.path = "../source/Scripts/?.lua;" .. package.path

local json = require("pmo_json")

local source = {
    enabled = true,
    count = 42,
    multiplier = 1.25,
    title = "Unicode: 原则 / 日本語 / ไทย",
    escaped = "line one\nline two\t\"quoted\"",
    choices = { "safe", "balanced", "extreme" },
    nested = {
        minimum = 0.2,
        maximum = 10,
    },
}

local encoded = json.encode(source)
local decoded = json.decode(encoded)

assert(decoded.enabled == source.enabled)
assert(decoded.count == source.count)
assert(decoded.multiplier == source.multiplier)
assert(decoded.title == source.title)
assert(decoded.escaped == source.escaped)
assert(decoded.choices[2] == "balanced")
assert(decoded.nested.minimum == 0.2)
assert(decoded.nested.maximum == 10)
assert(json.decode('"\\u539f\\u5219"') == "原则")

local invalid = {
    '{"unfinished":',
    '[1,]',
    '"unterminated',
    'true trailing',
}
for _, value in ipairs(invalid) do
    assert(not pcall(json.decode, value))
end

print("Mod Options Framework JSON specification passed")
