import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Naye order par boli jane wali awaz ka text.
///
/// APP KA NAAM BADLE TO SIRF YAHAN BADLEIN — maslan
/// 'Naya Naam! Naya order aa gaya hai.' Awaz browser ki
/// speechSynthesis se banti hai, koi audio file nahi,
/// is liye naam badalna aik line ka kaam hai.
const String orderVoiceAlertText =
    'Grocery Ghar! Naya order aa gaya hai.';

JSObject? get _synth =>
    globalContext.getProperty('speechSynthesis'.toJS) as JSObject?;

JSObject _newUtterance(String text) {
  final ctor =
      globalContext.getProperty('SpeechSynthesisUtterance'.toJS) as JSFunction;
  return ctor.callAsConstructor(text.toJS) as JSObject;
}

/// Bolti awaz chalao. Urdu voice mile to woh, warna
/// Hindi, warna browser ki default voice.
void speakOrderAlert() {
  try {
    final synth = _synth;
    if (synth == null) return;
    final utterance = _newUtterance(orderVoiceAlertText);
    utterance.setProperty('lang'.toJS, 'ur-PK'.toJS);
    utterance.setProperty('rate'.toJS, 0.95.toJS);
    utterance.setProperty('volume'.toJS, 1.0.toJS);
    final voices = (synth.callMethod('getVoices'.toJS) as JSArray).toDart;
    JSObject? chosen;
    for (final prefix in ['ur', 'hi']) {
      for (final v in voices) {
        final voice = v as JSObject;
        final lang =
            (voice.getProperty('lang'.toJS) as JSString?)?.toDart ?? '';
        if (lang.toLowerCase().startsWith(prefix)) {
          chosen = voice;
          break;
        }
      }
      if (chosen != null) break;
    }
    if (chosen != null) utterance.setProperty('voice'.toJS, chosen);
    synth.callMethod('cancel'.toJS);
    synth.callMethod('speak'.toJS, utterance);
  } catch (_) {
    // Awaz na chale to panel ka kaam na ruke.
  }
}

/// Pehli user interaction par speechSynthesis unlock karo.
void unlockOrderVoice() {
  try {
    final synth = _synth;
    if (synth == null) return;
    final utterance = _newUtterance('');
    utterance.setProperty('volume'.toJS, 0.toJS);
    synth.callMethod('speak'.toJS, utterance);
  } catch (_) {}
}
