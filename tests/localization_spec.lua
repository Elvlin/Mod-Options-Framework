package.path = "../source/Scripts/?.lua;" .. package.path

local active_language = "en"
StaticFindObject = function()
    return {
        GetCurrentLanguage = function()
            return active_language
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

for _, case in ipairs(cases) do
    active_language = case[1]
    package.loaded.localization = nil
    local localization = require("localization")
    assert(localization.language() == case[2])
    assert(localization.text("mod_options") ~= "")
    assert(localization.text("apply") ~= "")
    assert(localization.text("page", 1, 2) ~= "")
end

print("Mod Options Framework localization specification passed")
