import ChajdaCore
import SwiftUI

extension Color {
  static let jade = Color(
    nsColor: NSColor(name: nil) { look in
      look.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        ? NSColor(srgbRed: 0.30, green: 0.85, blue: 0.70, alpha: 1)
        : NSColor(srgbRed: 0.015, green: 0.45, blue: 0.36, alpha: 1)
    })
  static let panel = Color(
    nsColor: NSColor(name: nil) { look in
      look.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        ? NSColor(srgbRed: 0.115, green: 0.135, blue: 0.14, alpha: 1)
        : NSColor(srgbRed: 0.953, green: 0.964, blue: 0.966, alpha: 1)
    })
}
struct Hint: View {
  let text: String
  var body: some View {
    Text(text).font(.system(size: 11, weight: .medium, design: .rounded)).foregroundStyle(
      .secondary
    )
    .padding(.horizontal, 5).frame(height: 19)
    .background(.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 4))
    .overlay(RoundedRectangle(cornerRadius: 4).stroke(.secondary.opacity(0.21), lineWidth: 0.7))
  }
}

struct ChajdaIcon: View {
  let size: CGFloat

  var body: some View {
    if let image = NSImage(named: "AppIcon") ?? NSApp.applicationIconImage {
      Image(nsImage: image).resizable().scaledToFit().frame(width: size, height: size)
        .accessibilityHidden(true)
    }
  }
}

struct SidePanel: View {
  @ObservedObject var model: Model
  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(spacing: 10) {
        ChajdaIcon(size: 39)
        Text(L("찾다")).font(.system(size: 22, weight: .bold))
      }.padding(.leading, 16).padding(.top, 45).padding(.bottom, 22)
      Text(L("검색 위치")).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
        .padding(.leading, 22).padding(.bottom, 8)
      ScrollView {
        VStack(spacing: 3) {
          position(L("전체 위치"), "square.grid.2x2", nil, model.counts.count)
          ForEach(Array(model.roots.enumerated()), id: \.element) { i, path in
            let name = URL(fileURLWithPath: path).lastPathComponent
            position(
              ["Desktop": L("바탕화면"), "Documents": L("문서"), "Downloads": L("다운로드")][name]
                ?? (name.isEmpty ? path : name),
              ["Desktop": "desktopcomputer", "Documents": "doc", "Downloads": "arrow.down.circle"][
                name] ?? "folder",
              i, model.counts.counts.indices.contains(i) ? model.counts.counts[i] : 0
            )
            .help(path)
            .contextMenu {
              Button(L("Finder에서 열기")) { NSWorkspace.shared.open(URL(fileURLWithPath: path)) }
              Button(L("검색 위치에서 제외")) { model.remove(i) }
            }
          }
          Button {
            model.add()
          } label: {
            Label(L("폴더 추가"), systemImage: "plus")
              .padding(.leading, 10).frame(maxWidth: .infinity, alignment: .leading).frame(
                height: 34
              )
              .contentShape(Rectangle())
          }.buttonStyle(.plain).foregroundStyle(.secondary).padding(.top, 6)
        }.padding(.horizontal, 11)
      }
      Spacer(minLength: 8)
      HStack(spacing: 7) {
        Circle().fill(model.busy ? Color.orange : Color.jade).frame(width: 7, height: 7)
        Text(
          model.busy
            ? L("파일 목록 만드는 중") : String(format: L("%@개 색인됨"), model.counts.count.formatted())
        )
        .font(.system(size: 12)).foregroundStyle(.secondary)
        Spacer()
        Button {
          model.rebuild()
        } label: {
          Image(systemName: "arrow.clockwise")
        }
        .buttonStyle(.plain).help(L("목록 새로고침 (⌘R)"))
      }.padding(.horizontal, 19).padding(.vertical, 13)
      Divider().padding(.horizontal, 15)
      Button {
        model.showOptions.toggle()
      } label: {
        HStack {
          Image(systemName: "gearshape")
          Text(L("검색 설정")).lineLimit(1).minimumScaleFactor(0.8)
          Spacer()
          Text("⌘ ,").font(.caption)
        }.padding(.horizontal, 19).frame(height: 42).contentShape(Rectangle())
      }
      .buttonStyle(.plain).foregroundStyle(.secondary)
      .popover(isPresented: $model.showOptions, arrowEdge: .trailing) {
        ScrollView {
          VStack(alignment: .leading, spacing: 12) {
            Text(L("검색 설정")).font(.headline)
            HStack {
              Text(L("전역 단축키"))
              Spacer()
              ShortcutMenu(model: model)
            }
            if let issue = model.hotKeyError { Text(issue).foregroundStyle(.orange) }
            Toggle(L("비슷한 이름 찾기"), isOn: $model.fuzzy)
            Toggle(L("인덱스 저장"), isOn: $model.persist)
              .onChange(of: model.persist) { _, _ in model.save() }
            if model.cacheError { Text(L("인덱스를 저장할 수 없습니다.")).foregroundStyle(.orange) }
            Toggle(L("숨김 파일 및 폴더 포함"), isOn: $model.hidden)
              .onChange(of: model.hidden) { _, _ in model.save() }
            Toggle(L("개발용 폴더 제외"), isOn: $model.skipDev)
              .onChange(of: model.skipDev) { _, _ in model.save() }
            Text(L("node_modules, .git, dist, .build 등 빌드 결과와 의존성 폴더를 건너뜁니다."))
              .font(.callout).foregroundStyle(.secondary).fixedSize(
                horizontal: false, vertical: true)
            Divider()
            Text(L("폴더를 우클릭하면 검색 위치에서 제외할 수 있습니다. 원본 파일은 유지됩니다."))
            if model.counts.skipped > 0 {
              Text(L("열 수 없는 폴더가 있습니다. 시스템 설정의 개인정보 보호 및 보안에서 파일 및 폴더 권한을 확인하세요.")).foregroundStyle(
                .orange)
            }
            if !model.watching && !model.roots.isEmpty {
              Text(L("변경 감지에 실패했습니다. ⌘R로 새로고침하세요.")).foregroundStyle(.orange)
            }
            Text(L("인덱스에는 파일명, 경로, 수정일, 크기가 저장됩니다. 저장을 끄면 이 Mac에 저장한 인덱스를 지웁니다.")).foregroundStyle(
              .secondary)
            Divider()
            Link("Alpsoft Inc.", destination: URL(string: "https://alpsoft.io")!)
          }.toggleStyle(.switch).frame(width: 325, alignment: .leading).padding(20)
        }.frame(width: 370, height: 410)
      }
    }
  }
  func position(_ name: String, _ icon: String, _ i: Int?, _ count: Int) -> some View {
    let selected = model.scope == i
    return Button {
      model.changeScope(i)
    } label: {
      HStack(spacing: 9) {
        Image(systemName: icon).font(.system(size: 14, weight: .medium)).frame(width: 19)
          .foregroundStyle(selected ? Color.jade : Color.secondary)
        Text(name).font(.system(size: 13, weight: selected ? .semibold : .regular)).lineLimit(1)
        Spacer(minLength: 2)
        Text(count.formatted()).font(.system(size: 11, design: .rounded)).monospacedDigit()
          .foregroundStyle(selected ? Color.jade : Color.secondary)
      }.padding(.horizontal, 10).frame(height: 36)
        .background(
          selected ? Color.jade.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 8)
        )
        .contentShape(Rectangle())
    }.buttonStyle(.plain)
  }
}

struct Landing: View {
  @ObservedObject var model: Model
  var body: some View {
    VStack(spacing: 0) {
      Spacer()
      ZStack {
        RoundedRectangle(cornerRadius: 10).fill(Color.jade.opacity(0.11))
          .frame(width: 65, height: 82).rotationEffect(.degrees(-15)).offset(x: -15, y: -2)
        RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .textBackgroundColor))
          .overlay(
            RoundedRectangle(cornerRadius: 10).stroke(Color.jade.opacity(0.6), lineWidth: 1.8)
          )
          .frame(width: 65, height: 82).shadow(color: .black.opacity(0.06), radius: 5, y: 4)
          .overlay(
            VStack(alignment: .leading, spacing: 7) {
              ForEach([40, 29, 34, 24], id: \.self) { i in
                Capsule().fill(Color.jade.opacity(0.33)).frame(width: CGFloat(i), height: 3)
              }
            }
          ).rotationEffect(.degrees(5))
        Circle().fill(Color(nsColor: .textBackgroundColor)).frame(width: 43, height: 43).offset(
          x: 28, y: 19)
        Image(systemName: "magnifyingglass").font(.system(size: 52, weight: .semibold))
          .foregroundStyle(Color.jade)
          .offset(x: 34, y: 24)
        Image(systemName: "sparkle").font(.system(size: 20)).foregroundStyle(.orange).offset(
          x: 48, y: -36)
      }.frame(height: 112)
      Text(model.roots.isEmpty ? L("검색할 폴더를 추가하세요") : L("어떤 파일을 찾고 있나요?"))
        .font(.system(size: 24, weight: .bold)).padding(.top, 23)
      if model.roots.isEmpty {
        Button(L("폴더 추가")) { model.add() }.buttonStyle(.borderedProminent).padding(.top, 20)
      } else {
        Text(L("파일 이름이 정확히 기억나지 않아도 괜찮아요.")).multilineTextAlignment(.center).padding(
          .horizontal, 14
        )
        .font(.system(size: 14)).foregroundStyle(.secondary).padding(.top, 10)
        HStack(spacing: 12) {
          let sample = L("견적서")
          example(sample, L("파일명"))
          if Bundle.main.preferredLocalizations.first == "ko" {
            example("ㄱㅈㅅ", L("초성"))
            example("ruswjrtj", L("한영 오타"))
          } else {
            example("cafe", "Café")
            example("ㄱㅈㅅ", L("초성"))
          }
          example(sample + " pdf", L("확장자"))
        }.padding(.top, 27)
      }
      Spacer()
      Spacer().frame(height: 40)
    }.frame(maxWidth: .infinity)
  }
  func example(_ s: String, _ label: String) -> some View {
    Button {
      model.text = s
      model.focusToken += 1
    } label: {
      VStack(spacing: 5) {
        Text(s).font(.system(size: 14, weight: .medium)).foregroundStyle(Color.jade)
        Text(label).font(.system(size: 11.5)).foregroundStyle(.secondary)
      }.lineLimit(1).minimumScaleFactor(0.75).frame(width: 122, height: 62)
        .background(Color.jade.opacity(0.05), in: RoundedRectangle(cornerRadius: 11))
        .overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.jade.opacity(0.17)))
    }.buttonStyle(.plain)
  }
}
