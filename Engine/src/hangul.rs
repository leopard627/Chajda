//! Filename keys are normalized; the original filesystem path is never rewritten.
use unicode_normalization::UnicodeNormalization;
const CHO: &str = "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ";
const JUNG: &str = "ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ";
const JONG: &str = " ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ";

pub fn compact(s: &str) -> String {
    s.nfc()
        .filter(|c| !c.is_whitespace())
        .flat_map(char::to_lowercase)
        .collect()
}

fn at(table: &str, c: char) -> Option<usize> {
    table.chars().position(|ch| ch == c)
}
pub fn initials(s: &str) -> Option<String> {
    if !s.chars().any(|c| ('가'..='힣').contains(&c)) {
        return None;
    }
    let mut out = String::new();
    for c in s.chars() {
        out.push(if ('가'..='힣').contains(&c) {
            CHO.chars().nth((c as usize - 0xac00) / 588).unwrap()
        } else {
            c
        });
    }
    Some(out)
}
pub fn is_initials(s: &str) -> bool {
    s.chars().any(|c| CHO.contains(c))
        && s.chars()
            .all(|c| CHO.contains(c) || c.is_ascii_digit() || c.is_ascii_punctuation())
}
fn keyboard(c: char) -> char {
    match c {
        'R' => 'ㄲ',
        'E' => 'ㄸ',
        'Q' => 'ㅃ',
        'T' => 'ㅆ',
        'W' => 'ㅉ',
        'O' => 'ㅒ',
        'P' => 'ㅖ',
        _ if c.is_ascii_alphabetic() => "ㅁㅠㅊㅇㄷㄹㅎㅗㅑㅓㅏㅣㅡㅜㅐㅔㅂㄱㄴㅅㅕㅍㅈㅌㅛㅋ"
            .chars()
            .nth(c.to_ascii_lowercase() as usize - 97)
            .unwrap(),
        _ => c,
    }
}
fn pair(a: char, b: char) -> Option<char> {
    Some(match (a, b) {
        ('ㅗ', 'ㅏ') => 'ㅘ',
        ('ㅗ', 'ㅐ') => 'ㅙ',
        ('ㅗ', 'ㅣ') => 'ㅚ',
        ('ㅜ', 'ㅓ') => 'ㅝ',
        ('ㅜ', 'ㅔ') => 'ㅞ',
        ('ㅜ', 'ㅣ') => 'ㅟ',
        ('ㅡ', 'ㅣ') => 'ㅢ',
        ('ㄱ', 'ㅅ') => 'ㄳ',
        ('ㄴ', 'ㅈ') => 'ㄵ',
        ('ㄴ', 'ㅎ') => 'ㄶ',
        ('ㄹ', 'ㄱ') => 'ㄺ',
        ('ㄹ', 'ㅁ') => 'ㄻ',
        ('ㄹ', 'ㅂ') => 'ㄼ',
        ('ㄹ', 'ㅅ') => 'ㄽ',
        ('ㄹ', 'ㅌ') => 'ㄾ',
        ('ㄹ', 'ㅍ') => 'ㄿ',
        ('ㄹ', 'ㅎ') => 'ㅀ',
        ('ㅂ', 'ㅅ') => 'ㅄ',
        _ => return None,
    })
}
/// Two-beolsik lookahead distinguishes a final consonant from the next syllable.
pub fn correction(s: &str) -> Option<String> {
    if !s.is_ascii() || s.len() < 2 {
        return None;
    }
    let a: Vec<_> = s.chars().map(keyboard).collect();
    let get = |i| a.get(i).copied().unwrap_or('\0');
    let mut out = String::new();
    let (mut i, mut syllables) = (0, 0);
    while i < a.len() {
        let (Some(l), Some(mut v)) = (at(CHO, get(i)), at(JUNG, get(i + 1))) else {
            out.push(get(i));
            i += 1;
            continue;
        };
        i += 2;
        if let Some(j) = pair(get(i - 1), get(i)).and_then(|c| at(JUNG, c)) {
            v = j;
            i += 1
        }
        let mut t = 0;
        if !JUNG.contains(get(i + 1)) {
            if let Some(k) = at(JONG, get(i)).filter(|&n| n != 0) {
                t = k;
                i += 1;
                if !JUNG.contains(get(i + 1)) {
                    if let Some(j) = pair(get(i - 1), get(i)).and_then(|c| at(JONG, c)) {
                        t = j;
                        i += 1
                    }
                }
            }
        }
        out.push(char::from_u32((0xac00 + (l * 21 + v) * 28 + t) as u32).unwrap());
        syllables += 1;
    }
    (syllables > 0).then_some(out)
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn ime() {
        for (en, ko) in [
            ("ruswjrtj", "견적서"),
            ("ghltk", "회사"),
            ("dksud", "아녕"),
            ("dkssud", "안녕"),
            ("rkqt", "값"),
            ("rkqtdl", "값이"),
            ("Rhc", "꽃"),
            ("gmlakd", "희망"),
            ("tkdjq", "사업"),
        ] {
            assert_eq!(correction(en).as_deref(), Some(ko), "{en}");
        }
    }
    #[test]
    fn normalization() {
        assert_eq!(compact("견 적서.PdF"), "견적서.pdf");
        assert_eq!(initials("견적서.pdf").unwrap(), "ㄱㅈㅅ.pdf");
        assert!(is_initials("ㄱㅈㅅ"));
    }
}
