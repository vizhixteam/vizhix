/// Short label shown inside the globe, in the language's own script.
/// Add one line here for each new language.
const Map<String, String> _languageLabels = {
  'English': 'EN',
  'Tamil': 'த',
  'Hindi': 'हि',
  'Spanish': 'ES',
  'French': 'FR',
  'Arabic': 'ع',
  'Bengali': 'বা',
  'Telugu': 'తె',
  'Malayalam': 'മ',
  'Kannada': 'ಕ',
  'Japanese': '日',
  'Korean': '한',
  'Chinese': '中',
  'Indonesian': 'ID',
  'Portuguese': 'PT',
  'German': 'DE',
  'Russian': 'Р',
};

/// Returns the globe label for a language. Falls back to the first
/// two letters of the name, so a new language still shows something.
String languageLabel(String language) {
  final known = _languageLabels[language];
  if (known != null) return known;
  final name = language.trim();
  if (name.isEmpty) return '?';
  return name.length <= 2
      ? name.toUpperCase()
      : name.substring(0, 2).toUpperCase();
}
