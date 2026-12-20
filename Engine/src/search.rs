use crate::{
    hangul::{compact, correction, is_initials},
    index::{Engine, Item},
};
use serde::{Deserialize, Serialize};
use std::{
    cmp::Ordering,
    path::{Path, PathBuf},
    time::Instant,
};

#[derive(Deserialize)]
pub struct Query {
    pub text: String,
    pub root: Option<usize>,
    pub kind: String,
    pub order: String,
    pub limit: usize,
    pub fuzzy: bool,
}
#[derive(Serialize)]
pub struct Hit {
    pub path: PathBuf,
    pub folder: bool,
    pub modified: u64,
    pub bytes: u64,
}
#[derive(Serialize)]
pub struct Results {
    pub items: Vec<Hit>,
    pub total: usize,
    pub fuzzy: bool,
    pub alternative: Option<String>,
    #[serde(rename = "extensionFilter")]
    pub extension_filter: Option<String>,
    pub millis: f64,
}
struct Term {
    simplified: Option<String>,
    key: String,
    ext: Option<String>,
    initial: bool,
    alternative: Option<String>,
}
impl Term {
    fn parse(s: &str) -> Self {
        let mut words: Vec<_> = s.split_whitespace().collect();
        let mut ext = None;
        if let Some(last) = words.last() {
            let lower = last.to_ascii_lowercase();
            let e = lower.trim_start_matches('.');
            let known = matches!(
                e,
                "pdf"
                    | "png"
                    | "jpg"
                    | "jpeg"
                    | "webp"
                    | "gif"
                    | "heic"
                    | "hwp"
                    | "hwpx"
                    | "doc"
                    | "docx"
                    | "xls"
                    | "xlsx"
                    | "ppt"
                    | "pptx"
                    | "txt"
                    | "csv"
                    | "key"
                    | "pages"
                    | "numbers"
                    | "zip"
                    | "mp4"
                    | "mov"
                    | "mp3"
                    | "md"
                    | "psd"
                    | "ai"
                    | "fig"
                    | "svg"
                    | "json"
                    | "tsx"
                    | "swift"
                    | "rs"
            );
            if (known && words.len() > 1)
                || (last.starts_with('.')
                    && !e.is_empty()
                    && e.chars().all(|c| c.is_ascii_alphanumeric()))
            {
                ext = Some(format!(".{e}"));
                words.pop();
            }
        }
        let raw = words.join("");
        let key = compact(&raw);
        let initial = is_initials(&key);
        let alternative = correction(&raw);
        Self {
            simplified: crate::fold::simplified(&key),
            key,
            initial,
            alternative,
            ext,
        }
    }
    fn typo_key(&self) -> Option<Vec<char>> {
        let chars: Vec<_> = self.key.chars().collect();
        if (chars.len() >= 3 && chars.iter().all(|c| ('가'..='힣').contains(c)))
            || (chars.len() >= 5 && chars.iter().all(char::is_ascii_alphabetic))
        {
            Some(chars)
        } else {
            None
        }
    }
    // A single jamo change or a Latin substitution, only after an empty exact search.
    fn near(&self, item: &Item, needle: &[char]) -> bool {
        if self
            .ext
            .as_ref()
            .is_some_and(|ext| item.folder || !item.key.ends_with(ext))
        {
            return false;
        }
        let name: Vec<_> = item.key.chars().collect();
        name.windows(needle.len()).any(|part| {
            let mut changed = false;
            for (&x, &y) in part.iter().zip(needle) {
                if x == y {
                    continue;
                }
                if changed {
                    return false;
                }
                changed = true;
                if x.is_ascii_alphabetic() && y.is_ascii_alphabetic() {
                    continue;
                }
                if !('가'..='힣').contains(&x) || !('가'..='힣').contains(&y) {
                    return false;
                }
                let (a, b) = (x as u32 - 0xac00, y as u32 - 0xac00);
                if (a / 588 != b / 588) as u32
                    + (a / 28 % 21 != b / 28 % 21) as u32
                    + (a % 28 != b % 28) as u32
                    != 1
                {
                    return false;
                }
            }
            changed
        })
    }
    fn score(&self, item: &Item) -> Option<u8> {
        if self
            .ext
            .as_ref()
            .is_some_and(|ext| item.folder || !item.key.ends_with(ext))
        {
            return None;
        }
        if self.key.is_empty() {
            return Some(0);
        }
        let score = |name: &str, needle: &str| -> Option<u8> {
            if !name.contains(needle) {
                return None;
            }
            if name == needle
                || name
                    .rsplit_once('.')
                    .is_some_and(|(base, _)| base == needle)
            {
                Some(0)
            } else if name.starts_with(needle) {
                Some(1)
            } else {
                Some(2)
            }
        };
        if let Some(d) = score(&item.key, &self.key) {
            return Some(d);
        }
        if self.initial {
            return score(item.initials.as_ref()?, &self.key);
        }
        if item.simplified.is_some() || self.simplified.is_some() {
            let name = item.simplified.as_deref().unwrap_or(&item.key);
            let query = self.simplified.as_deref().unwrap_or(&self.key);
            if let Some(d) = score(name, query) {
                return Some(d + 3);
            }
        }
        score(&item.key, self.alternative.as_ref()?).map(|s| s + 6)
    }
}
struct Match<'a> {
    dir: &'a Path,
    item: &'a Item,
    score: u8,
}
impl Engine {
    pub fn search(&self, q: Query) -> Option<Results> {
        let start = Instant::now();
        let term = Term::parse(&q.text);
        let tree = self.tree.read().ok()?;
        let scope = match q.root {
            Some(i) => Some(self.options.roots.get(i)?),
            None => None,
        };
        let mut hits = Vec::new();
        let mut corrected = false;
        for (dir, files) in &tree.dirs {
            if scope.is_some_and(|root| !dir.starts_with(root)) {
                continue;
            }
            for item in files {
                if (q.kind == "files" && item.folder) || (q.kind == "folders" && !item.folder) {
                    continue;
                }
                if let Some(score) = term.score(item) {
                    corrected |= score >= 6;
                    hits.push(Match { dir, item, score });
                }
            }
        }
        let mut fuzzy = false;
        if q.fuzzy && hits.is_empty() {
            if let Some(needle) = term.typo_key() {
                for (dir, files) in &tree.dirs {
                    if scope.is_some_and(|root| !dir.starts_with(root)) {
                        continue;
                    }
                    for item in files {
                        if (q.kind == "files" && item.folder)
                            || (q.kind == "folders" && !item.folder)
                        {
                            continue;
                        }
                        if term.near(item, &needle) {
                            fuzzy = true;
                            hits.push(Match {
                                dir,
                                item,
                                score: 9,
                            });
                        }
                    }
                }
            }
        }
        let compare = |a: &Match, b: &Match| {
            let (x, y) = (a.item, b.item);
            let order = match q.order.as_str() {
                "name" => x.key.cmp(&y.key),
                "size" => y.bytes.cmp(&x.bytes),
                "date" => Ordering::Equal,
                _ => a.score.cmp(&b.score),
            };
            order
                .then_with(|| y.modified.cmp(&x.modified))
                .then_with(|| x.name.cmp(&y.name))
                .then_with(|| a.dir.cmp(b.dir))
        };
        let total = hits.len();
        if hits.len() > q.limit {
            hits.select_nth_unstable_by(q.limit, compare);
            hits.truncate(q.limit)
        }
        hits.sort_unstable_by(compare);
        let items = hits
            .into_iter()
            .map(|m| Hit {
                path: m.dir.join(&m.item.name),
                folder: m.item.folder,
                modified: m.item.modified,
                bytes: m.item.bytes,
            })
            .collect();
        Some(Results {
            items,
            total,
            fuzzy,
            extension_filter: term.ext,
            alternative: term.alternative.filter(|_| corrected),
            millis: start.elapsed().as_secs_f64() * 1000.,
        })
    }
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn multilingual_search() {
        for (query, name) in [
            ("cafe", "Café"),
            ("café", "CAFE"),
            ("strasse", "Straße"),
            ("ca phe", "Cà phê"),
            ("dang", "Đặng"),
            ("lodz", "Łódź"),
            ("sao paulo", "São Paulo"),
            ("istanbul", "İstanbul"),
            ("αθηνα", "Αθήνα"),
            ("σος", "ΣΟΣ"),
            ("елка", "Ёлка"),
            ("سلام", "سَلَام"),
            ("שלום", "שָׁלוֹם"),
            ("が", "が"),
            ("हिंदी", "हिंदी"),
            ("한글", "한글"),
        ] {
            let f = Item::new(format!("{name}.pdf"), false, 0, 0);
            assert!(Term::parse(query).score(&f).is_some(), "{query} {name}");
            assert!(Term::parse(&format!("{query} jpg")).score(&f).is_none());
        }
        for (query, name) in [
            ("か", "が"),
            ("и", "й"),
            ("कि", "की"),
            ("বাল", "বল"),
            ("ขา", "ค่า"),
        ] {
            assert!(Term::parse(query)
                .score(&Item::new(name.into(), false, 0, 0))
                .is_none());
        }
    }
    #[test]
    fn one_typo() {
        let file = Item::new("서울 견적서.pdf".into(), false, 0, 0);
        for (text, expected) in [
            ("견젹서", true),
            ("견젹서 jpg", false),
            ("건젹서", false),
            ("견젹", false),
        ] {
            let term = Term::parse(text);
            assert_eq!(
                term.typo_key().is_some_and(|k| term.near(&file, &k)),
                expected
            );
        }
    }
    #[test]
    fn filename() {
        let file = Item::new("견 적서.PDF".into(), false, 0, 12);
        for q in [
            "견적서",
            "견 적서",
            "ㄱㅈㅅ",
            "ruswjrtj",
            "견적서 pdf",
            ".pdf",
            "ㄱㅈㅅ .PDF",
            "견적서.pdf",
        ] {
            assert!(Term::parse(q).score(&file).is_some(), "{q}");
        }
        for q in ["견적서 jpg", "ㄱㅅ", "계약서"] {
            assert!(Term::parse(q).score(&file).is_none())
        }
        assert_eq!(
            Term::parse("ruswjrtj").score(&Item::new("ruswjrtj.pdf".into(), false, 4, 8)),
            Some(0)
        );
    }
}
