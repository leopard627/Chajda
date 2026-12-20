//! Auxiliary search keys. Keep canonical spelling for ranking and filesystem paths.
//! Avoid global stripping of combining marks: some distinguish vowels and consonants.
use unicode_normalization::UnicodeNormalization;

pub fn simplified(key: &str) -> Option<String> {
    if key.is_ascii() {
        return None;
    }
    let mut out = String::with_capacity(key.len());
    let mut base = ' ';
    for c in key.nfd() {
        match c {
            '\u{0300}'..='\u{036f}'
                if matches!(base,
                'a'..='z' | '\u{00c0}'..='\u{024f}' | '\u{0370}'..='\u{03ff}') =>
            {
                continue
            }
            // Arabic vowel signs, Qur'anic superscript alef and elongation.
            '\u{0640}'
            | '\u{064b}'..='\u{0652}'
            | '\u{0670}'
            | '\u{0591}'..='\u{05bd}'
            | '\u{05bf}'
            | '\u{05c1}'..='\u{05c2}'
            | '\u{05c4}'..='\u{05c5}'
            | '\u{05c7}' => continue,
            _ => {}
        }
        base = c;
        match c {
            'ß' => out.push_str("ss"),
            'æ' => out.push_str("ae"),
            'œ' => out.push_str("oe"),
            'ø' => out.push('o'),
            'ł' => out.push('l'),
            'đ' | 'ð' => out.push('d'),
            'ı' => out.push('i'),
            'ς' => out.push('σ'),
            // Keep distinct Cyrillic short i, Ukrainian yi and other letters.
            '\u{0308}' if out.ends_with('е') => {}
            _ => out.push(c),
        }
    }
    let normalized: String = out.nfc().collect();
    (!normalized.is_empty() && normalized != key).then_some(normalized)
}
