package.path = "../source/Scripts/?.lua;" .. package.path

local active_language = "en"
StaticFindObject = function()
    return {
        GetCurrentLanguage = function()
            return active_language
        end,
    }
end

local function reflected_fstring(value)
    return {
        ToString = function()
            return value
        end,
    }
end

local cases = {
    { "en", "en" },
    { "zh-CN", "zh-Hans" },
    { "zh-TW", "zh-Hant" },
    { "ja-JP", "ja" },
    { "fr-FR", "fr" },
    { "it-IT", "it" },
    { "de-DE", "de" },
    { "es", "es-ES" },
    { "es-MX", "es-419" },
    { "pt-BR", "pt-BR" },
    { "ru-RU", "ru" },
    { "ko-KR", "ko" },
    { "id-ID", "id" },
    { "th-TH", "th" },
    { "tr-TR", "tr" },
    { "vi-VN", "vi" },
    { "pl-PL", "pl" },
}

local function assert_language(raw, expected)
    active_language = raw
    package.loaded.localization = nil
    local localization = require("localization")
    assert(localization.language() == expected)
    assert(localization.text("mod_options") ~= "")
    assert(localization.text("apply") ~= "")
    assert(localization.text("restart_now") ~= "")
    assert(localization.text("quit_now") ~= "")
    assert(localization.text("restarting") ~= "")
    assert(localization.text("quitting") ~= "")
    assert(localization.text("restart_failed") ~= "")
    assert(localization.text("page", 1, 2) ~= "")
    local consumer_labels = { en = "consumer fallback" }
    consumer_labels[expected] = "consumer translation"
    assert(localization.localized(consumer_labels) == "consumer translation")
end

for _, case in ipairs(cases) do
    assert_language(case[1], case[2])
    assert_language(reflected_fstring(case[1]), case[2])
end

assert_language({}, "en")

print("Mod Options Framework localization specification passed")
