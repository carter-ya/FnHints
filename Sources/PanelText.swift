// SPDX-License-Identifier: LicenseRef-MITNC-1.0

import Foundation

struct PanelText: Equatable {
  let title: String
  let labels: [String]

  static func preferred(_ identifiers: [String]) -> PanelText {
    for identifier in identifiers {
      let language = Locale.Language(identifier: identifier)
      guard var code = language.languageCode?.identifier else { continue }
      if code == "zh" {
        code = language.script?.identifier == "Hant" ? "zh-Hant" : "zh-Hans"
      }
      if let text = translations[code] { return text }
    }
    return translations["en"]!
  }

  // Labels follow the physical F1–F12 order, including in right-to-left languages.
  static let translations: [String: PanelText] = [
    "en": PanelText(title: "Right Control shortcuts", labels: [
      "Dimmer", "Brighter", "Mission Ctrl", "Apps", "Dictation", "Focus",
      "Previous", "Play/Pause", "Next", "Mute", "Vol down", "Vol up",
    ]),
    "zh-Hans": PanelText(title: "右 Ctrl 快捷键", labels: [
      "亮度减", "亮度加", "调度中心", "应用", "听写", "勿扰模式",
      "上一首", "播放 / 暂停", "下一首", "静音", "音量减", "音量加",
    ]),
    "zh-Hant": PanelText(title: "右 Ctrl 快速鍵", labels: [
      "降低亮度", "提高亮度", "指揮中心", "應用程式", "聽寫", "勿擾模式",
      "上一首", "播放 / 暫停", "下一首", "靜音", "降低音量", "提高音量",
    ]),
    "ja": PanelText(title: "右 Ctrl のショートカット", labels: [
      "暗くする", "明るくする", "ウインドウ一覧", "アプリ", "音声入力", "おやすみモード",
      "前の曲", "再生/一時停止", "次の曲", "消音", "音量を下げる", "音量を上げる",
    ]),
    "ko": PanelText(title: "오른쪽 Ctrl 단축키", labels: [
      "밝기 감소", "밝기 증가", "윈도우 보기", "앱", "받아쓰기", "방해금지",
      "이전 곡", "재생/일시정지", "다음 곡", "음소거", "음량 감소", "음량 증가",
    ]),
    "es": PanelText(title: "Atajos con Ctrl derecho", labels: [
      "Brillo −", "Brillo +", "Ventanas", "Apps", "Dictado", "No molestar",
      "Anterior", "Repr./Pausa", "Siguiente", "Silenciar", "Volumen −", "Volumen +",
    ]),
    "fr": PanelText(title: "Raccourcis avec Ctrl droit", labels: [
      "Luminosité −", "Luminosité +", "Fenêtres", "Apps", "Dictée", "Concentration",
      "Précédent", "Lire/Pause", "Suivant", "Muet", "Volume −", "Volume +",
    ]),
    "de": PanelText(title: "Kurzbefehle mit rechter Strg-Taste", labels: [
      "Dunkler", "Heller", "Fenster", "Apps", "Diktat", "Nicht stören",
      "Zurück", "Play/Pause", "Weiter", "Stumm", "Leiser", "Lauter",
    ]),
    "it": PanelText(title: "Scorciatoie con Ctrl destro", labels: [
      "Luminosità −", "Luminosità +", "Finestre", "App", "Dettatura", "Non disturbare",
      "Precedente", "Play/Pausa", "Successivo", "Muto", "Volume −", "Volume +",
    ]),
    "pt": PanelText(title: "Atalhos com Ctrl direito", labels: [
      "Brilho −", "Brilho +", "Janelas", "Apps", "Ditado", "Não perturbe",
      "Anterior", "Tocar/Pausar", "Próxima", "Silenciar", "Volume −", "Volume +",
    ]),
    "ru": PanelText(title: "Сочетания с правым Ctrl", labels: [
      "Яркость −", "Яркость +", "Все окна", "Программы", "Диктовка", "Не беспокоить",
      "Назад", "Пуск/Пауза", "Вперёд", "Без звука", "Тише", "Громче",
    ]),
    "ar": PanelText(title: "اختصارات زر التحكم الأيمن", labels: [
      "سطوع أقل", "سطوع أكثر", "كل النوافذ", "التطبيقات", "إملاء", "عدم الإزعاج",
      "السابق", "تشغيل/إيقاف مؤقت", "التالي", "كتم الصوت", "خفض الصوت", "رفع الصوت",
    ]),
    "hi": PanelText(title: "दाएँ Ctrl के शॉर्टकट", labels: [
      "चमक घटाएँ", "चमक बढ़ाएँ", "सभी विंडो", "ऐप्स", "डिक्टेशन", "परेशान न करें",
      "पिछला", "चलाएँ/रोकें", "अगला", "म्यूट", "आवाज़ घटाएँ", "आवाज़ बढ़ाएँ",
    ]),
    "id": PanelText(title: "Pintasan Ctrl kanan", labels: [
      "Redupkan", "Terangkan", "Jendela", "App", "Dikte", "Jangan Ganggu",
      "Sebelumnya", "Putar/Jeda", "Berikutnya", "Bisukan", "Volume −", "Volume +",
    ]),
    "tr": PanelText(title: "Sağ Ctrl kestirmeleri", labels: [
      "Parlaklık −", "Parlaklık +", "Pencereler", "Uygulamalar", "Dikte", "Rahatsız Etme",
      "Önceki", "Çal/Duraklat", "Sonraki", "Sessiz", "Sesi azalt", "Sesi artır",
    ]),
    "vi": PanelText(title: "Phím tắt với Ctrl phải", labels: [
      "Tối hơn", "Sáng hơn", "Cửa sổ", "Ứng dụng", "Đọc chính tả", "Không làm phiền",
      "Bài trước", "Phát/Tạm dừng", "Bài sau", "Tắt tiếng", "Giảm âm", "Tăng âm",
    ]),
  ]
}
