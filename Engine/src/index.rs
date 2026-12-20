use crate::hangul;
use serde::{Deserialize, Serialize};
use std::{
    collections::{HashMap, HashSet},
    fs,
    path::{Path, PathBuf},
    sync::{
        atomic::{AtomicBool, Ordering},
        RwLock,
    },
    time::UNIX_EPOCH,
};

#[derive(Deserialize, Serialize, PartialEq)]
pub struct Options {
    pub roots: Vec<PathBuf>,
    pub hidden: bool,
    pub skip_dev: bool,
}
#[derive(Serialize, Deserialize)]
pub struct Item {
    pub name: String,
    pub key: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub simplified: Option<String>,
    pub initials: Option<String>,
    pub folder: bool,
    pub modified: u64,
    pub bytes: u64,
}
impl Item {
    pub fn new(name: String, folder: bool, modified: u64, bytes: u64) -> Self {
        let key = hangul::compact(&name);
        let initials = hangul::initials(&key);
        Self {
            name,
            simplified: crate::fold::simplified(&key),
            key,
            initials,
            folder,
            modified,
            bytes,
        }
    }
}
#[derive(Default, Serialize, Deserialize)]
pub struct Tree {
    pub dirs: HashMap<PathBuf, Vec<Item>>,
    pub denied: HashSet<PathBuf>,
}
pub struct Engine {
    pub options: Options,
    pub tree: RwLock<Tree>,
    pub cancelled: AtomicBool,
}
#[derive(Serialize)]
pub struct Stats {
    pub count: usize,
    pub skipped: usize,
    pub counts: Vec<usize>,
}
impl Engine {
    pub fn new(options: Options) -> Self {
        Self {
            options,
            tree: Default::default(),
            cancelled: AtomicBool::new(false),
        }
    }
    fn skip(&self, name: &str) -> bool {
        (!self.options.hidden && name.starts_with('.'))
            || (self.options.skip_dev
                && matches!(
                    name,
                    ".git"
                        | "node_modules"
                        | "dist"
                        | "DerivedData"
                        | ".build"
                        | ".next"
                        | ".venv"
                        | "__pycache__"
                        | "target"
                        | "Pods"
                        | "vendor"
                ))
    }
    fn bundle(name: &str) -> bool {
        [
            ".app",
            ".framework",
            ".photoslibrary",
            ".bundle",
            ".pages",
            ".numbers",
            ".key",
            ".rtfd",
            ".xcodeproj",
            ".playground",
        ]
        .iter()
        .any(|ext| name.ends_with(ext))
    }
    fn walk(&self, dir: &Path, tree: &mut Tree, recursive: bool) {
        if self.cancelled.load(Ordering::Relaxed) || tree.dirs.contains_key(dir) {
            return;
        }
        let Ok(entries) = fs::read_dir(dir) else {
            tree.denied.insert(dir.to_owned());
            return;
        };
        let mut items = Vec::new();
        let mut children = Vec::new();
        for entry in entries {
            if self.cancelled.load(Ordering::Relaxed) {
                return;
            }
            let Ok(entry) = entry else { continue };
            let Ok(name) = entry.file_name().into_string() else {
                continue;
            };
            if name.starts_with('.') && !self.options.hidden {
                continue;
            }
            let Ok(meta) = entry.metadata() else { continue };
            let folder = meta.is_dir();
            if folder && self.skip(&name) {
                continue;
            }
            let package = folder && Self::bundle(&name);
            if recursive && folder && !package {
                children.push(entry.path())
            }
            let modified = meta
                .modified()
                .ok()
                .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
                .map_or(0, |d| d.as_secs());
            items.push(Item::new(
                name,
                folder && !package,
                modified,
                if folder { 0 } else { meta.len() },
            ));
        }
        tree.dirs.insert(dir.to_owned(), items);
        for child in children {
            self.walk(&child, tree, true)
        }
    }
    fn permitted(&self, path: &Path) -> bool {
        self.options.roots.iter().any(|root| {
            let Ok(relative) = path.strip_prefix(root) else {
                return false;
            };
            let mut current = root.clone();
            for part in relative.iter() {
                let Some(name) = part.to_str() else {
                    return false;
                };
                if self.skip(name) || Self::bundle(name) || name == ".." {
                    return false;
                }
                current.push(name);
                if current.is_symlink() {
                    return false;
                }
            }
            true
        })
    }
    pub fn scan(&self, changes: &[PathBuf]) -> Option<Stats> {
        let mut additions = Tree::default();
        let mut removals = HashSet::new();
        let full = changes.is_empty() || changes.len() > 512;
        if full {
            for root in &self.options.roots {
                self.walk(root, &mut additions, true)
            }
        } else {
            let mut parents = HashSet::new();
            let mut subtrees = HashSet::new();
            {
                let old = self.tree.read().ok()?;
                for path in changes {
                    if path
                        .file_name()
                        .and_then(|n| n.to_str())
                        .is_some_and(|n| self.skip(n))
                        && !self.options.roots.contains(path)
                    {
                        continue;
                    }
                    // A package or symlink can change the listing of its parent
                    // even though its own contents must never be traversed.
                    if let Some(parent) = path.parent().filter(|p| self.permitted(p)) {
                        parents.insert(parent.to_owned());
                    }
                    let directory = self.permitted(path) && path.is_dir();
                    if old.dirs.contains_key(path) || old.denied.contains(path) || directory {
                        removals.insert(path.clone());
                        if directory {
                            subtrees.insert(path.clone());
                        }
                    }
                }
            }
            for dir in subtrees {
                self.walk(&dir, &mut additions, true)
            }
            for dir in parents {
                if dir.is_dir() {
                    self.walk(&dir, &mut additions, false)
                }
            }
        }
        if self.cancelled.load(Ordering::Relaxed) {
            return None;
        }
        let mut tree = self.tree.write().ok()?;
        if full {
            *tree = additions
        } else {
            for dir in removals {
                tree.dirs.retain(|path, _| !path.starts_with(&dir));
                tree.denied.retain(|path| !path.starts_with(&dir));
            }
            for dir in additions.dirs.keys() {
                tree.denied.remove(dir);
            }
            for dir in &additions.denied {
                tree.dirs.remove(dir);
            }
            tree.dirs.extend(additions.dirs);
            tree.denied.extend(additions.denied);
        }
        Some(self.stats(&tree))
    }
    fn stats(&self, tree: &Tree) -> Stats {
        let mut stats = Stats {
            count: 0,
            skipped: tree.denied.len(),
            counts: vec![0; self.options.roots.len()],
        };
        for (dir, items) in &tree.dirs {
            stats.count += items.len();
            for (i, root) in self.options.roots.iter().enumerate() {
                if dir.starts_with(root) {
                    stats.counts[i] += items.len()
                }
            }
        }
        stats
    }
    pub fn snapshot(&self) -> Option<String> {
        let tree = self.tree.read().ok()?;
        serde_json::to_string(&(2u32, &self.options, &*tree)).ok()
    }
    pub fn restore(&self, bytes: &[u8]) -> Option<Stats> {
        let (version, options, mut tree): (u32, Options, Tree) =
            serde_json::from_slice(bytes).ok()?;
        if !(1..=2).contains(&version)
            || self.options != options
            || self.cancelled.load(Ordering::Relaxed)
        {
            return None;
        }
        if version == 1 {
            for item in tree.dirs.values_mut().flatten() {
                item.simplified = crate::fold::simplified(&item.key);
            }
        }
        // Reject malformed paths even if the local cache was edited by hand.
        for (dir, files) in &tree.dirs {
            if !options.roots.iter().any(|root| dir.starts_with(root))
                || dir
                    .components()
                    .any(|c| c == std::path::Component::ParentDir)
                || files.iter().any(|f| {
                    f.name.is_empty()
                        || f.name == "."
                        || f.name == ".."
                        || f.name.contains(['/', '\0'])
                })
            {
                return None;
            }
        }
        let stats = self.stats(&tree);
        *self.tree.write().ok()? = tree;
        Some(stats)
    }
}
