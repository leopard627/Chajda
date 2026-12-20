import ChajdaCore
import SwiftUI
import UniformTypeIdentifiers

struct ResultList: View {
  @ObservedObject var model: Model
  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 12) {
        Picker(L("종류"), selection: $model.kind) {
          ForEach(Kind.allCases, id: \.self) { k in Text(k.title).tag(k) }
        }.pickerStyle(.segmented).labelsHidden().fixedSize().layoutPriority(1)
        Spacer(minLength: 3)
        Text(String(format: L("%@개"), model.matches.total.formatted())).monospacedDigit()
          .foregroundStyle(.secondary)
        Divider().frame(height: 14)
        Menu {
          Picker(L("정렬"), selection: $model.sort) {
            ForEach(Sort.allCases, id: \.self) { s in Text(s.title).tag(s) }
          }
        } label: {
          Label(model.sort.title, systemImage: "arrow.up.arrow.down")
        }.menuStyle(.borderlessButton).fixedSize()
      }.padding(.horizontal, 23).padding(.bottom, 16)
      if model.matches.fuzzy {
        Label(L("정확히 일치하는 이름이 없어 비슷한 결과를 표시합니다."), systemImage: "text.magnifyingglass")
          .font(.system(size: 12)).foregroundStyle(.secondary)
          .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 23).padding(
            .bottom, 12)
      }
      if let alt = model.matches.alternative {
        HStack(spacing: 5) {
          Image(systemName: "keyboard")
          Text(L("한영 오타 보정"))
          Button(alt) {
            model.text = alt + (model.matches.extensionFilter.map { " " + $0 } ?? "")
            model.focusToken += 1
          }
          .foregroundStyle(Color.jade).fontWeight(.semibold).buttonStyle(.plain)
          Text(L("결과도 포함했어요"))
          Spacer()
        }.font(.system(size: 12)).foregroundStyle(.secondary)
          .padding(.horizontal, 23).padding(.bottom, 12)
      }
      HStack(spacing: 10) {
        Text(L("이름 및 위치")).frame(maxWidth: .infinity, alignment: .leading)
        Text(L("수정일")).frame(width: 134, alignment: .leading)
        Text(L("크기")).lineLimit(1).minimumScaleFactor(0.75).frame(width: 76, alignment: .trailing)
        Spacer().frame(width: 27)
      }.padding(.horizontal, 24).font(.system(size: 11.5, weight: .medium))
        .foregroundStyle(.secondary).frame(height: 30)
        .background(Color.secondary.opacity(0.055))
      Divider()
      if model.matches.items.isEmpty {
        VStack(spacing: 12) {
          if model.busy || model.searching {
            ProgressView().controlSize(.small)
            Text(L("파일을 찾는 중…"))
          } else {
            Image(systemName: "doc.text.magnifyingglass").font(.system(size: 38))
            Text(L("일치하는 이름이 없습니다")).font(.headline).foregroundStyle(.primary)
            Text(L("검색어를 줄이거나 검색 위치를 확인해 보세요."))
            if model.scope != nil || model.kind != .all {
              Button(L("전체 위치에서 다시 찾기")) {
                model.scope = nil
                model.kind = .all
              }
            }
          }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).foregroundStyle(.secondary)
      } else {
        ScrollViewReader { proxy in
          ScrollView {
            LazyVStack(spacing: 0) {
              ForEach(model.matches.items) { row in
                FileRow(model: model, entry: row).id(row.id)
              }
              if model.matches.items.count < model.matches.total {
                Button(L("결과 더 보기")) { model.more() }.padding(14)
              }
            }.padding(.horizontal, 10).padding(.vertical, 5)
          }
          .onChange(of: model.selection) { _, id in
            if let id { proxy.scrollTo(id) }
          }
        }
      }
    }
  }
}
private struct FileRow: View {
  @ObservedObject var model: Model
  let entry: Entry
  @State private var hovering = false
  private var selected: Bool { model.selection == entry.path }
  private var name: Text {
    let n = entry.url.lastPathComponent.precomposedStringWithCanonicalMapping
    let query = model.text.trimmingCharacters(in: .whitespacesAndNewlines)
    let words = [query, model.matches.alternative, query.components(separatedBy: " ").first]
      .compactMap { $0 }
    for w in words where !w.isEmpty {
      if let r = n.range(of: w, options: [.caseInsensitive, .diacriticInsensitive]) {
        return Text(String(n[..<r.lowerBound])) + Text(String(n[r])).bold().foregroundColor(.jade)
          + Text(String(n[r.upperBound...]))
      }
    }
    return Text(n)
  }
  private static let formatter: DateFormatter = {
    let f = DateFormatter()
    f.dateStyle = .short
    f.timeStyle = .short
    return f
  }()
  var body: some View {
    HStack(spacing: 10) {
      HStack(spacing: 11) {
        Image(
          nsImage: NSWorkspace.shared.icon(
            for: entry.folder
              ? .folder : UTType(filenameExtension: entry.url.pathExtension) ?? .data)
        )
        .resizable().frame(width: 33, height: 33)
        VStack(alignment: .leading, spacing: 4) {
          name.font(.system(size: 14, weight: .medium)).lineLimit(1).truncationMode(.middle)
          Text("\u{2066}" + entry.parentLabel(demo: model.demo) + "\u{2069}").font(
            .system(size: 11.5)
          ).foregroundStyle(
            .secondary
          ).lineLimit(1)
            .truncationMode(.middle)
        }
      }.frame(maxWidth: .infinity, alignment: .leading)
      Text(Self.formatter.string(from: Date(timeIntervalSince1970: entry.modified)))
        .font(.system(size: 11.5)).monospacedDigit().foregroundStyle(.secondary)
        .frame(width: 134, alignment: .leading)
      Text(
        entry.folder
          ? "—" : ByteCountFormatter.string(fromByteCount: entry.bytes, countStyle: .file)
      )
      .font(.system(size: 12)).foregroundStyle(.secondary).frame(width: 76, alignment: .trailing)
      .lineLimit(1).minimumScaleFactor(0.8)
      Button {
        model.reveal(entry)
      } label: {
        Image(systemName: "folder").foregroundStyle(selected ? Color.jade : Color.secondary)
          .frame(width: 27, height: 26)
          .background(.secondary.opacity(0.10), in: RoundedRectangle(cornerRadius: 6))
      }.buttonStyle(.plain).help(L("Finder에서 보기")).opacity(hovering || selected ? 1 : 0)
    }
    .padding(.horizontal, 14).frame(height: 58)
    .background(
      RoundedRectangle(cornerRadius: 9).fill(
        selected ? Color.jade.opacity(0.12) : Color.secondary.opacity(hovering ? 0.065 : 0))
    )
    .contentShape(Rectangle())
    .onHover { hovering = $0 }
    .onTapGesture(count: 2) { model.open(entry) }
    .onTapGesture {
      model.selection = entry.path
      model.rowMode = true
    }
    .contextMenu {
      Button(L("열기")) { model.open(entry) }
      Button(L("미리보기")) {
        model.selection = entry.path
        model.rowMode = true
        Preview.shared.toggle(entry.url)
      }
      Button(L("Finder에서 보기")) { model.reveal(entry) }
      Button(L("경로 복사")) { model.copy(entry) }
    }.help(entry.path)
  }
}

extension Entry {
  func parentLabel(demo: Bool) -> String {
    let p = url.deletingLastPathComponent().path
    if demo {
      let labels = ["Desktop": L("바탕화면"), "Downloads": L("다운로드"), "Documents": L("문서")]
      let parts = p.components(separatedBy: "/").drop(while: { labels[$0] == nil })
      return "~/" + parts.map { labels[$0] ?? $0 }.joined(separator: "/")
    }
    return (p as NSString).abbreviatingWithTildeInPath
  }
}
