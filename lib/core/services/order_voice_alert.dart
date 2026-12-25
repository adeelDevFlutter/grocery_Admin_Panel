import 'dart:js_interop';

/// Naye order par boli jane wali awaz ka text.
///
/// APP KA NAAM BADLE TO SIRF YAHAN BADLEIN — maslan
/// 'Naya Naam! Naya order aa gaya hai.' Awaz browser ki
/// speechSynthesis se banti hai, koi audio file nahi,
/// is liye naam badalna aik line ka kaam hai.
const String orderVoiceAlertText =
    'Grocery Ghar! Naya order aa gaya hai.';

@JS('window.speechSynthesis')
external _SpeechSynthesis? get _synth;

extension type _SpeechSynthesis(JSObject _) implements JSObject {
  external void speak(_Utterance utterance);
  external void cancel();
  external JSArray<_Voice> getVoices();
}

extension type _Voice(JSObject _) implements JSObject {
  external String get lang;
}

@JS('SpeechSynthesisUtterance')
extension type _Utterance._(JSObject _) implements JSObject {
  external factory _Utterance(String text);
  external set lang(String value);
  external set rate(double value);
  external set volume(double value);
  external set voice(_Voice? value);
}

/// Bolti awaz chalao. Urdu voice mile to woh, warna
/// Hindi, warna browser ki default voice.
/// Browser autoplay policy: page par pehle click ke
/// baad hi awaz chalti hai — panel mein login click
/// ho chuka hota hai, is liye aam tor par chalegi.
void speakOrderAlert() {
  try {
    final synth = _synth;
    if (synth == null) return;
    final utterance = _Utterance(orderVoiceAlertText)
      ..lang = 'ur-PK'
      ..rate = 0.95
      ..volume = 1.0;
    final voices = synth.getVoices().toDart;
    _Voice? chosen;
    for (final prefix in ['ur', 'hi']) {
      for (final v in voices) {
        if (v.lang.toLowerCase().startsWith(prefix)) {
          chosen = v;
          break;
        }
      }
      if (chosen != null) break;
    }
    if (chosen != null) utterance.voice = chosen;
    synth.cancel();
    synth.speak(utterance);
  } catch (_) {
    // Awaz na chale to panel ka kaam na ruke.
  }
}

/// Pehli user interaction par speechSynthesis unlock
/// karo (khaamosh utterance) taaki asal order par
/// awaz rukawat ke baghair chale.
void unlockOrderVoice() {
  try {
    final synth = _synth;
    if (synth == null) return;
    final utterance = _Utterance('')..volume = 0;
    synth.speak(utterance);
  } catch (_) {}
}
