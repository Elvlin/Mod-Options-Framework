local localization = {}

local keys = {
    "mod_options", "title", "choose_mod", "no_mods", "empty_help",
    "apply", "defaults", "back", "previous", "next", "on", "off",
    "page", "registered", "staged", "defaults_staged", "applied",
    "restart_mod", "restart_game", "invalid_value", "invalid_schema",
    "settings_unavailable", "text_too_long",
    "restart_now", "quit_now", "restarting", "quitting", "restart_failed",
}

local compact = {
    en = {
        "Mod Options", "MOD OPTIONS", "Choose a mod to configure.", "No compatible mods registered.",
        "Install a mod that supports Mod Options Framework, then restart the game.",
        "Apply", "Restore Defaults", "Back", "Previous", "Next", "ON", "OFF",
        "Page %d / %d", "%d compatible mod(s)", "Unapplied changes.",
        "Defaults staged. Select Apply to save.", "Applied and saved.",
        "Applied. The consumer mod will restart.", "Applied. A game restart is required.",
        "Invalid value for %s.", "Invalid registration: %s", "Settings storage is unavailable.",
        "%s is longer than %d characters.",
        "Save & restart game", "Save & quit game", "Saving and restarting Palworld…",
        "Saving and closing Palworld. Start it again to load the new settings.",
        "The restart could not start. Restart Palworld manually.",
    },
    ["zh-Hans"] = {
        "模组选项", "模组选项", "选择要配置的模组。", "没有已注册的兼容模组。",
        "安装支持 Mod Options Framework 的模组，然后重新启动游戏。",
        "应用", "恢复默认值", "返回", "上一页", "下一页", "开", "关",
        "第 %d / %d 页", "%d 个兼容模组", "存在未应用的更改。",
        "已暂存默认值。选择“应用”保存。", "已应用并保存。",
        "已应用。使用方模组将重新启动。", "已应用。需要重新启动游戏。",
        "%s 的值无效。", "注册无效：%s", "设置存储不可用。",
        "%s 超过 %d 个字符。",
        "保存并重启游戏", "保存并退出游戏", "正在保存并重启 Palworld…",
        "正在保存并关闭 Palworld。请重新启动以加载新设置。",
        "无法开始重启。请手动重启 Palworld。",
    },
    ["zh-Hant"] = {
        "模組選項", "模組選項", "選擇要設定的模組。", "沒有已註冊的相容模組。",
        "安裝支援 Mod Options Framework 的模組，然後重新啟動遊戲。",
        "套用", "還原預設值", "返回", "上一頁", "下一頁", "開", "關",
        "第 %d / %d 頁", "%d 個相容模組", "有尚未套用的變更。",
        "已暫存預設值。選擇「套用」儲存。", "已套用並儲存。",
        "已套用。使用方模組將重新啟動。", "已套用。需要重新啟動遊戲。",
        "%s 的值無效。", "註冊無效：%s", "設定儲存不可用。",
        "%s 超過 %d 個字元。",
        "儲存並重新啟動遊戲", "儲存並退出遊戲", "正在儲存並重新啟動 Palworld…",
        "正在儲存並關閉 Palworld。請重新啟動以載入新設定。",
        "無法開始重新啟動。請手動重新啟動 Palworld。",
    },
    ja = {
        "MODオプション", "MODオプション", "設定するMODを選択してください。", "対応MODが登録されていません。",
        "Mod Options Framework対応MODをインストールしてゲームを再起動してください。",
        "適用", "デフォルトに戻す", "戻る", "前へ", "次へ", "オン", "オフ",
        "%d / %d ページ", "対応MOD: %d", "未適用の変更があります。",
        "デフォルト値を準備しました。適用で保存します。", "適用して保存しました。",
        "適用しました。対象MODを再起動します。", "適用しました。ゲームの再起動が必要です。",
        "%s の値が無効です。", "登録が無効です: %s", "設定を保存できません。",
        "%s は%d文字を超えています。",
        "保存してゲームを再起動", "保存してゲームを終了", "保存して Palworld を再起動しています…",
        "保存して Palworld を終了します。新しい設定を読み込むには再度起動してください。",
        "再起動を開始できませんでした。Palworld を手動で再起動してください。",
    },
    fr = {
        "Options des mods", "OPTIONS DES MODS", "Choisissez un mod à configurer.", "Aucun mod compatible enregistré.",
        "Installez un mod compatible avec Mod Options Framework, puis redémarrez le jeu.",
        "Appliquer", "Valeurs par défaut", "Retour", "Précédent", "Suivant", "OUI", "NON",
        "Page %d / %d", "%d mod(s) compatible(s)", "Modifications non appliquées.",
        "Valeurs par défaut préparées. Sélectionnez Appliquer.", "Appliqué et enregistré.",
        "Appliqué. Le mod utilisateur va redémarrer.", "Appliqué. Redémarrez le jeu.",
        "Valeur incorrecte pour %s.", "Enregistrement incorrect : %s", "Stockage des paramètres indisponible.",
        "%s dépasse %d caractères.",
        "Sauvegarder et redémarrer le jeu", "Sauvegarder et quitter le jeu", "Sauvegarde et redémarrage de Palworld…",
        "Sauvegarde et fermeture de Palworld. Relancez-le pour charger les nouveaux réglages.",
        "Le redémarrage n'a pas pu démarrer. Redémarrez Palworld manuellement.",
    },
    it = {
        "Opzioni mod", "OPZIONI MOD", "Scegli un mod da configurare.", "Nessun mod compatibile registrato.",
        "Installa un mod che supporta Mod Options Framework e riavvia il gioco.",
        "Applica", "Ripristina predefiniti", "Indietro", "Precedente", "Successivo", "ON", "OFF",
        "Pagina %d / %d", "%d mod compatibili", "Modifiche non applicate.",
        "Predefiniti preparati. Seleziona Applica.", "Applicato e salvato.",
        "Applicato. Il mod verrà riavviato.", "Applicato. È necessario riavviare il gioco.",
        "Valore non valido per %s.", "Registrazione non valida: %s", "Archivio impostazioni non disponibile.",
        "%s supera %d caratteri.",
        "Salva e riavvia il gioco", "Salva ed esci dal gioco", "Salvataggio e riavvio di Palworld…",
        "Salvataggio e chiusura di Palworld. Riavvialo per caricare le nuove impostazioni.",
        "Impossibile avviare il riavvio. Riavvia Palworld manualmente.",
    },
    de = {
        "Mod-Optionen", "MOD-OPTIONEN", "Wähle eine Mod zum Konfigurieren.", "Keine kompatible Mod registriert.",
        "Installiere eine Mod mit Pal-Mod-Options-Unterstützung und starte das Spiel neu.",
        "Anwenden", "Standard wiederherstellen", "Zurück", "Vorherige", "Nächste", "AN", "AUS",
        "Seite %d / %d", "%d kompatible Mod(s)", "Nicht angewendete Änderungen.",
        "Standardwerte vorgemerkt. Anwenden wählen.", "Angewendet und gespeichert.",
        "Angewendet. Die Mod wird neu gestartet.", "Angewendet. Ein Spielneustart ist erforderlich.",
        "Ungültiger Wert für %s.", "Ungültige Registrierung: %s", "Einstellungsspeicher nicht verfügbar.",
        "%s ist länger als %d Zeichen.",
        "Speichern & Spiel neu starten", "Speichern & Spiel beenden", "Palworld wird gespeichert und neu gestartet…",
        "Palworld wird gespeichert und beendet. Starte es erneut, um die neuen Einstellungen zu laden.",
        "Der Neustart konnte nicht gestartet werden. Starte Palworld manuell neu.",
    },
    ["es-ES"] = {
        "Opciones de mods", "OPCIONES DE MODS", "Elige un mod para configurar.", "No hay mods compatibles registrados.",
        "Instala un mod compatible con Mod Options Framework y reinicia el juego.",
        "Aplicar", "Restaurar valores", "Atrás", "Anterior", "Siguiente", "SÍ", "NO",
        "Página %d / %d", "%d mod(s) compatible(s)", "Cambios sin aplicar.",
        "Valores predeterminados preparados. Selecciona Aplicar.", "Aplicado y guardado.",
        "Aplicado. El mod se reiniciará.", "Aplicado. Es necesario reiniciar el juego.",
        "Valor no válido para %s.", "Registro no válido: %s", "El almacenamiento no está disponible.",
        "%s supera %d caracteres.",
        "Guardar y reiniciar el juego", "Guardar y salir del juego", "Guardando y reiniciando Palworld…",
        "Guardando y cerrando Palworld. Vuelve a iniciarlo para cargar los nuevos ajustes.",
        "No se pudo iniciar el reinicio. Reinicia Palworld manualmente.",
    },
    ["es-419"] = {
        "Opciones de mods", "OPCIONES DE MODS", "Elige un mod para configurar.", "No hay mods compatibles registrados.",
        "Instala un mod compatible con Mod Options Framework y reinicia el juego.",
        "Aplicar", "Restaurar valores", "Atrás", "Anterior", "Siguiente", "SÍ", "NO",
        "Página %d / %d", "%d mod(s) compatible(s)", "Cambios sin aplicar.",
        "Valores predeterminados preparados. Selecciona Aplicar.", "Aplicado y guardado.",
        "Aplicado. El mod se reiniciará.", "Aplicado. Se requiere reiniciar el juego.",
        "Valor no válido para %s.", "Registro no válido: %s", "El almacenamiento no está disponible.",
        "%s supera %d caracteres.",
        "Guardar y reiniciar el juego", "Guardar y salir del juego", "Guardando y reiniciando Palworld…",
        "Guardando y cerrando Palworld. Vuelve a abrirlo para cargar la nueva configuración.",
        "No se pudo iniciar el reinicio. Reinicia Palworld manualmente.",
    },
    ["pt-BR"] = {
        "Opções de mods", "OPÇÕES DE MODS", "Escolha um mod para configurar.", "Nenhum mod compatível registrado.",
        "Instale um mod compatível com Mod Options Framework e reinicie o jogo.",
        "Aplicar", "Restaurar padrões", "Voltar", "Anterior", "Próximo", "LIG.", "DESL.",
        "Página %d / %d", "%d mod(s) compatível(is)", "Alterações não aplicadas.",
        "Padrões preparados. Selecione Aplicar.", "Aplicado e salvo.",
        "Aplicado. O mod será reiniciado.", "Aplicado. É necessário reiniciar o jogo.",
        "Valor inválido para %s.", "Registro inválido: %s", "Armazenamento indisponível.",
        "%s excede %d caracteres.",
        "Salvar e reiniciar o jogo", "Salvar e sair do jogo", "Salvando e reiniciando o Palworld…",
        "Salvando e fechando o Palworld. Abra-o novamente para carregar as novas configurações.",
        "Não foi possível iniciar a reinicialização. Reinicie o Palworld manualmente.",
    },
    ru = {
        "Настройки модов", "НАСТРОЙКИ МОДОВ", "Выберите мод для настройки.", "Совместимые моды не зарегистрированы.",
        "Установите мод с поддержкой Mod Options Framework и перезапустите игру.",
        "Применить", "По умолчанию", "Назад", "Предыдущая", "Следующая", "ВКЛ", "ВЫКЛ",
        "Страница %d / %d", "Совместимых модов: %d", "Есть неприменённые изменения.",
        "Значения по умолчанию подготовлены. Нажмите «Применить».", "Применено и сохранено.",
        "Применено. Мод будет перезапущен.", "Применено. Требуется перезапуск игры.",
        "Недопустимое значение: %s.", "Недопустимая регистрация: %s", "Хранилище настроек недоступно.",
        "%s длиннее %d символов.",
        "Сохранить и перезапустить игру", "Сохранить и выйти из игры", "Сохранение и перезапуск Palworld…",
        "Сохранение и закрытие Palworld. Запустите игру снова, чтобы загрузить новые настройки.",
        "Не удалось запустить перезапуск. Перезапустите Palworld вручную.",
    },
    ko = {
        "모드 옵션", "모드 옵션", "설정할 모드를 선택하세요.", "등록된 호환 모드가 없습니다.",
        "Mod Options Framework 지원 모드를 설치한 뒤 게임을 다시 시작하세요.",
        "적용", "기본값 복원", "뒤로", "이전", "다음", "켜짐", "꺼짐",
        "%d / %d 페이지", "호환 모드 %d개", "적용되지 않은 변경 사항.",
        "기본값을 준비했습니다. 적용을 선택하세요.", "적용하고 저장했습니다.",
        "적용했습니다. 모드를 다시 시작합니다.", "적용했습니다. 게임을 다시 시작해야 합니다.",
        "%s 값이 올바르지 않습니다.", "등록 오류: %s", "설정 저장소를 사용할 수 없습니다.",
        "%s이(가) %d자를 초과합니다.",
        "저장 후 게임 재시작", "저장 후 게임 종료", "Palworld를 저장하고 재시작하는 중…",
        "Palworld를 저장하고 종료합니다. 새 설정을 불러오려면 다시 실행하세요.",
        "재시작을 시작할 수 없습니다. Palworld를 수동으로 재시작하세요.",
    },
    id = {
        "Opsi Mod", "OPSI MOD", "Pilih mod untuk dikonfigurasi.", "Tidak ada mod kompatibel yang terdaftar.",
        "Instal mod yang mendukung Mod Options Framework lalu mulai ulang game.",
        "Terapkan", "Pulihkan Bawaan", "Kembali", "Sebelumnya", "Berikutnya", "NYALA", "MATI",
        "Halaman %d / %d", "%d mod kompatibel", "Perubahan belum diterapkan.",
        "Nilai bawaan disiapkan. Pilih Terapkan.", "Diterapkan dan disimpan.",
        "Diterapkan. Mod akan dimulai ulang.", "Diterapkan. Game harus dimulai ulang.",
        "Nilai tidak valid untuk %s.", "Pendaftaran tidak valid: %s", "Penyimpanan tidak tersedia.",
        "%s lebih panjang dari %d karakter.",
        "Simpan & mulai ulang game", "Simpan & keluar dari game", "Menyimpan dan memulai ulang Palworld…",
        "Menyimpan dan menutup Palworld. Jalankan lagi untuk memuat pengaturan baru.",
        "Mulai ulang tidak dapat dimulai. Mulai ulang Palworld secara manual.",
    },
    th = {
        "ตัวเลือกม็อด", "ตัวเลือกม็อด", "เลือกม็อดที่ต้องการตั้งค่า", "ไม่มีม็อดที่รองรับลงทะเบียนอยู่",
        "ติดตั้งม็อดที่รองรับ Mod Options Framework แล้วเริ่มเกมใหม่",
        "ใช้", "คืนค่าเริ่มต้น", "กลับ", "ก่อนหน้า", "ถัดไป", "เปิด", "ปิด",
        "หน้า %d / %d", "ม็อดที่รองรับ %d รายการ", "มีการเปลี่ยนแปลงที่ยังไม่ได้ใช้",
        "เตรียมค่าเริ่มต้นแล้ว เลือกใช้เพื่อบันทึก", "ใช้และบันทึกแล้ว",
        "ใช้แล้ว ม็อดจะเริ่มใหม่", "ใช้แล้ว ต้องเริ่มเกมใหม่",
        "ค่าไม่ถูกต้องสำหรับ %s", "การลงทะเบียนไม่ถูกต้อง: %s", "ไม่สามารถใช้ที่เก็บการตั้งค่าได้",
        "%s ยาวเกิน %d ตัวอักษร",
        "บันทึกและรีสตาร์ทเกม", "บันทึกและออกจากเกม", "กำลังบันทึกและรีสตาร์ท Palworld…",
        "กำลังบันทึกและปิด Palworld เปิดเกมอีกครั้งเพื่อโหลดการตั้งค่าใหม่",
        "ไม่สามารถเริ่มการรีสตาร์ทได้ โปรดรีสตาร์ท Palworld ด้วยตนเอง",
    },
    tr = {
        "Mod Seçenekleri", "MOD SEÇENEKLERİ", "Yapılandırılacak modu seç.", "Kayıtlı uyumlu mod yok.",
        "Mod Options Framework destekli bir mod kur ve oyunu yeniden başlat.",
        "Uygula", "Varsayılanları Geri Yükle", "Geri", "Önceki", "Sonraki", "AÇIK", "KAPALI",
        "Sayfa %d / %d", "%d uyumlu mod", "Uygulanmamış değişiklikler.",
        "Varsayılanlar hazırlandı. Uygula'yı seç.", "Uygulandı ve kaydedildi.",
        "Uygulandı. Mod yeniden başlatılacak.", "Uygulandı. Oyun yeniden başlatılmalı.",
        "%s için geçersiz değer.", "Geçersiz kayıt: %s", "Ayar deposu kullanılamıyor.",
        "%s, %d karakterden uzun.",
        "Kaydet ve oyunu yeniden başlat", "Kaydet ve oyundan çık", "Palworld kaydediliyor ve yeniden başlatılıyor…",
        "Palworld kaydediliyor ve kapatılıyor. Yeni ayarları yüklemek için yeniden başlatın.",
        "Yeniden başlatma başlatılamadı. Palworld'ü elle yeniden başlatın.",
    },
    vi = {
        "Tùy Chọn Mod", "TÙY CHỌN MOD", "Chọn mod để cấu hình.", "Không có mod tương thích được đăng ký.",
        "Cài mod hỗ trợ Mod Options Framework rồi khởi động lại trò chơi.",
        "Áp Dụng", "Khôi Phục Mặc Định", "Quay Lại", "Trước", "Tiếp", "BẬT", "TẮT",
        "Trang %d / %d", "%d mod tương thích", "Thay đổi chưa áp dụng.",
        "Đã chuẩn bị giá trị mặc định. Chọn Áp Dụng.", "Đã áp dụng và lưu.",
        "Đã áp dụng. Mod sẽ khởi động lại.", "Đã áp dụng. Cần khởi động lại trò chơi.",
        "Giá trị không hợp lệ cho %s.", "Đăng ký không hợp lệ: %s", "Không thể dùng nơi lưu cài đặt.",
        "%s dài hơn %d ký tự.",
        "Lưu & khởi động lại trò chơi", "Lưu & thoát trò chơi", "Đang lưu và khởi động lại Palworld…",
        "Đang lưu và đóng Palworld. Hãy mở lại để tải cài đặt mới.",
        "Không thể bắt đầu khởi động lại. Hãy khởi động lại Palworld theo cách thủ công.",
    },
    pl = {
        "Opcje modów", "OPCJE MODÓW", "Wybierz mod do konfiguracji.", "Brak zarejestrowanych zgodnych modów.",
        "Zainstaluj mod obsługujący Mod Options Framework i uruchom grę ponownie.",
        "Zastosuj", "Przywróć domyślne", "Wstecz", "Poprzednia", "Następna", "WŁ.", "WYŁ.",
        "Strona %d / %d", "Zgodne mody: %d", "Niezastosowane zmiany.",
        "Przygotowano wartości domyślne. Wybierz Zastosuj.", "Zastosowano i zapisano.",
        "Zastosowano. Mod zostanie uruchomiony ponownie.", "Zastosowano. Wymagany restart gry.",
        "Nieprawidłowa wartość dla %s.", "Nieprawidłowa rejestracja: %s", "Magazyn ustawień jest niedostępny.",
        "%s ma więcej niż %d znaków.",
        "Zapisz i uruchom grę ponownie", "Zapisz i wyjdź z gry", "Zapisywanie i ponowne uruchamianie Palworld…",
        "Zapisywanie i zamykanie Palworld. Uruchom grę ponownie, aby wczytać nowe ustawienia.",
        "Nie udało się rozpocząć ponownego uruchomienia. Uruchom Palworld ponownie ręcznie.",
    },
}

local translations = {}
for language, values in pairs(compact) do
    if #values ~= #keys then
        error(string.format("Localization %s has %d values; expected %d", language, #values, #keys))
    end
    translations[language] = {}
    for index, key in ipairs(keys) do
        translations[language][key] = values[index]
    end
end

local key_capture_text = {
    en = "Press a key... (Esc to cancel)",
    ["zh-Hans"] = "按下一个按键…（Esc 取消）",
    ["zh-Hant"] = "按下一個按鍵…（Esc 取消）",
    ja = "キーを押してください…（Escでキャンセル）",
    fr = "Appuyez sur une touche… (Échap pour annuler)",
    it = "Premi un tasto… (Esc per annullare)",
    de = "Drücke eine Taste… (Esc zum Abbrechen)",
    ["es-ES"] = "Pulsa una tecla… (Esc para cancelar)",
    ["es-419"] = "Presiona una tecla… (Esc para cancelar)",
    ["pt-BR"] = "Pressione uma tecla… (Esc para cancelar)",
    ru = "Нажмите клавишу… (Esc — отмена)",
    ko = "키를 누르세요… (Esc 취소)",
    id = "Tekan tombol… (Esc untuk batal)",
    th = "กดปุ่ม… (Esc เพื่อยกเลิก)",
    tr = "Bir tuşa basın… (Esc ile iptal)",
    vi = "Nhấn một phím… (Esc để hủy)",
    pl = "Naciśnij klawisz… (Esc anuluje)",
}
for language, value in pairs(key_capture_text) do
    translations[language].press_key = value
end

local aliases = {
    ["zh-cn"] = "zh-Hans", ["zh-sg"] = "zh-Hans", ["zh-hans"] = "zh-Hans",
    ["zh-tw"] = "zh-Hant", ["zh-hk"] = "zh-Hant", ["zh-hant"] = "zh-Hant",
    ["ja-jp"] = "ja", ["fr-fr"] = "fr", ["it-it"] = "it", ["de-de"] = "de",
    ["es"] = "es-ES", ["es-mx"] = "es-419", ["pt"] = "pt-BR", ["pt-br"] = "pt-BR",
    ["ru-ru"] = "ru", ["ko-kr"] = "ko", ["id-id"] = "id", ["th-th"] = "th",
    ["tr-tr"] = "tr", ["vi-vn"] = "vi", ["pl-pl"] = "pl",
}

local current_language = "en"

local function language_string(value)
    if type(value) == "string" then
        return value
    elseif value == nil then
        return ""
    end

    -- Reflected FString returns are userdata on current UE4SS builds.
    -- Lua's tostring() formats that userdata as its wrapper address, so use
    -- FString:ToString() and accept only the resulting native Lua string.
    local ok, unwrapped = pcall(function()
        return value:ToString()
    end)
    return ok and type(unwrapped) == "string" and unwrapped or ""
end

local function normalize(language)
    language = language_string(language):gsub("_", "-")
    local lower = language:lower()
    if aliases[lower] ~= nil then
        return aliases[lower]
    end
    if translations[language] ~= nil then
        return language
    end
    local primary = lower:match("^([a-z]+)")
    return translations[primary] ~= nil and primary or "en"
end

function localization.refresh()
    local library = StaticFindObject(
        "/Script/Engine.Default__KismetInternationalizationLibrary"
    )
    local language = nil
    if library ~= nil then
        pcall(function()
            language = library:GetCurrentLanguage()
        end)
    end
    current_language = normalize(language)
    return current_language
end

function localization.language()
    return current_language
end

function localization.text(key, ...)
    local selected = translations[current_language] or translations.en
    local value = selected[key] or translations.en[key] or tostring(key)
    if select("#", ...) > 0 then
        local ok, formatted = pcall(string.format, value, ...)
        return ok and formatted or value
    end
    return value
end

function localization.localized(value)
    if type(value) == "string" then
        return value
    elseif type(value) ~= "table" then
        return ""
    end
    return value[current_language]
        or value[normalize(current_language)]
        or value.en
        or value["en-US"]
        or ""
end

localization.refresh()

return localization
