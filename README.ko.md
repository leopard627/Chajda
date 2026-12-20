# 찾다 · Chajda

[English](README.md) · 한국어

macOS에서 한글 파일과 폴더를 이름으로 찾는 검색 앱입니다. 문서 본문에만 ‘견적서’가 들어 있는 소스 파일은 결과에 섞이지 않습니다. Finder와 별도로 실행되며 Spotlight 설정은 그대로 유지합니다.

![영문 자판으로 견적서를 검색한 화면. 데모용 파일 6개가 보입니다.](Docs/search.png)

## 시작하기

macOS 14 이상에서 Apple Silicon과 Intel Mac을 지원합니다. [Homebrew](https://brew.sh/)로 설치하세요.

**0.2.0은 Apple 공증 전 버전입니다.** macOS가 배포용 앱의 실행을 차단할 수 있습니다. Xcode가 설치된 맥에서는 다음 명령으로 소스를 빌드해 실행할 수 있습니다. Homebrew가 빌드에 필요한 Rust도 설치합니다.

```sh
brew tap leopard627/tap
brew trust --formula leopard627/tap/chajda-source
brew install --formula leopard627/tap/chajda-source
chajda
```

이미 rustup을 쓴다면 설치 줄을 `HOMEBREW_CHAJDA_RUST_BIN="$(dirname "$(rustup which cargo)")" brew install --formula --with-local-rust leopard627/tap/chajda-source`로 바꾸면 됩니다. 제거하려면 `brew uninstall leopard627/tap/chajda-source`를 실행하세요.

### 미리 빌드된 앱

```sh
brew tap leopard627/tap
brew trust --cask leopard627/tap/chajda
brew install --cask leopard627/tap/chajda
open -a Chajda
```

`brew trust`는 찾다 설치 파일에만 적용됩니다. 구버전 Homebrew에서 이 명령을 지원하지 않으면 해당 줄을 건너뛰세요.

[릴리스](https://github.com/leopard627/Chajda/releases/latest)에서 공용 ZIP을 내려받아 Chajda.app을 응용 프로그램 폴더에 옮겨도 됩니다. 창을 닫아도 메뉴 막대에서 계속 실행됩니다. 완전히 종료하려면 ⌘Q를 누르세요. 화면 언어는 macOS의 언어 및 지역 설정을 따릅니다.

 첫 실행 시 바탕화면, 문서, 다운로드에 대한 접근 요청이 뜨면 검색할 폴더만 허용하세요. 사이드바의 **폴더 추가**로 다른 위치를 선택할 수 있습니다. 위치를 우클릭해 제외해도 원본은 유지됩니다.

| 입력 | 검색 방식 |
| --- | --- |
| `견적서` | 완성형과 자모 분리형(NFC·NFD), 공백이 있는 ‘견 적 서’까지 검색 |
| `ㄱㅈㅅ` | ‘견적서’, ‘기준서’처럼 초성이 일치하는 이름 검색 |
| `ruswjrtj` | 영문 그대로 검색하고 두벌식 한글 ‘견적서’도 함께 검색 |
| `견젹서` | 정확히 일치하는 결과가 없을 때 한글 자모 하나가 다른 이름도 검색 |
| `견적서 pdf` | PDF로 한정. 다른 확장자는 `견적서 .hwp`처럼 점을 붙여 지정 |
| `.xlsx` | 이름에 관계없이 해당 확장자만 검색 |

검색어의 공백은 붙여서 처리합니다. 여러 단어를 따로 찾는 AND 검색은 지원하지 않습니다. 결과는 200개씩 표시하며 관련도, 수정일, 이름, 크기로 정렬할 수 있습니다.

| 단축키 | 동작 |
| --- | --- |
| ⌥Space | 다른 앱에서 검색창 호출. 다른 앱이 먼저 등록했으면 메뉴 막대에서 열기 |
| Space | 방향키나 클릭으로 선택한 파일을 Quick Look으로 미리보기. 입력 중에는 공백 입력 |
| ⌘Y | 입력 중에도 선택된 결과 미리보기 |
| ⌘F | 검색어 선택 |
| ↑ ↓ | 결과 이동 |
| Return 또는 ⌘O | 열기 |
| ⌘Return | Finder에서 보기 |
| ⌥⌘C | 전체 경로 복사 |
| ⇧⌘O | 검색 위치 추가 |
| ⌘R | 전체 목록 다시 읽기 |
| ⌘, | 검색 설정 |
| Esc | 검색어 지우기. 검색어가 비어 있으면 위치와 종류 필터 초기화 |

## 로컬 검색과 권한

- SwiftUI 화면이 C 인터페이스를 통해 정적으로 연결된 Rust 엔진을 호출합니다. 검색 엔진은 이름, 경로, 종류, 수정 시각, 크기를 색인합니다. 검색할 때 파일 본문을 읽지 않습니다. 미리보기는 선택한 파일을 macOS Quick Look으로 엽니다. 앱 자체에서 서버로 데이터를 보내지 않습니다.
- 기본으로 검색 인덱스가 이 Mac의 사용자 전용 경로 `~/Library/Application Support/io.alpsoft.chajda/index-v1.json`에 평문으로 저장됩니다. 앱을 열면 이전 목록으로 검색을 시작하고 백그라운드에서 갱신합니다. 검색 설정에서 **인덱스 저장**을 끄면 저장된 인덱스를 지웁니다.
- 실행 중에는 FSEvents로 변경을 감지합니다. 외장 디스크를 재연결했거나 변경 사항이 보이지 않으면 ⌘R을 누르세요. 열 수 없는 폴더가 있다면 시스템 설정의 개인정보 보호 및 보안에서 파일 및 폴더 권한을 확인하세요.
- 기본적으로 점으로 시작하는 이름과 node_modules, .git, dist, target, .build 등 개발 폴더를 제외합니다. 검색 설정에서 바꿀 수 있습니다. 하위 심볼릭 링크와 .app, .pages 등 주요 패키지는 내부를 탐색하지 않습니다.

## 빌드와 테스트

macOS에서 Swift 5.10 이상과 macOS SDK를 포함하는 Xcode, 최신 안정판 Rust와 Cargo가 필요합니다. 첫 빌드에는 Cargo 의존성 다운로드가 필요합니다.

```sh
make test
make build
open dist/Chajda.app
```

`make engine`이 Rust 정적 라이브러리를 먼저 만듭니다. Swift 패키지만 따로 실행할 때도 이 단계가 필요합니다. `make demo`는 임시 샘플 폴더로 디버그 앱을 실행하고 화면을 `.build/check.png`로 저장합니다. 테스트는 임시 폴더를 사용합니다. `CHAJDA_SAMPLE=1 make test`를 실행하면 기본 세 폴더의 실제 이름을 읽어 검색 결과 건수와 시간을 추가로 확인합니다.

위 명령으로 직접 빌드한 결과는 현재 Mac 아키텍처용입니다. 로컬 임시 서명만 적용되며 Apple Developer ID 서명과 공증은 포함하지 않습니다. 다른 Mac에서 내려받은 앱의 실행이 차단되면 소스에서 빌드할 수 있습니다.

두 아키텍처의 Rust 타깃을 설치한 뒤 `make universal`로 공용 빌드를 만들 수 있습니다. 자세한 명령은 [영문 설명](README.md#build-from-source)을 참고하세요.

## 라이선스

[MIT](LICENSE) · [의존성 라이선스](THIRD-PARTY.txt)
