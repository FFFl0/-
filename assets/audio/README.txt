Звуковых файлов нет: короткие SFX генерируются процедурно в рантайме
(scripts/AudioManager.gd, _make_tone). Фоновая музыка — опциональна:
положите сюда music_menu.ogg и music_game.ogg, и AudioManager подхватит
их автоматически (см. MUSIC_FILES в AudioManager.gd). Без файлов игра
запускается и работает нормально, просто без фоновой музыки.
