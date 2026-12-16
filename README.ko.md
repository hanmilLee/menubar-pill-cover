# menubar-pill-cover

[English](README.md) · [웹사이트](https://hanmillee.github.io/menubar-pill-cover/ko/)

macOS 27 메뉴 막대에 뜨는 주황색 마이크 알약과 그 밖의 시스템 표시 알약을 가려 주는 앱입니다.

MenuBarPillCover는 macOS에서 끌 수 없는 알약 위에 검은색(또는 반투명) 캡슐을 덮어 주는 작은 메뉴 막대 도우미입니다. 대상은 앱이 녹음하는 동안 나타나는 주황색 마이크 알약과 파란색 "시스템 및 앱 보호 기능 오버라이드" 알약입니다.

| 적용 전 | 검은색(기본) | 반투명 |
| --- | --- | --- |
| ![적용 전](images/before.png) | ![적용 후, 검은색](images/after.png) | ![적용 후, 반투명](images/dim.png) |

## 만든 이유

macOS에는 이 알약을 숨기는 설정이 없습니다. 녹음 표시 점을 어둡게 만들던 예전 방식은 macOS 26.1부터 동작하지 않고, 앱별로 메뉴 막대 항목을 숨기는 도구를 쓰면 옆에 있는 아이콘이 밀려납니다. 이 앱은 시스템을 건드리지 않고 알약 위에 캡슐을 그리기만 하므로, 메뉴 막대의 나머지 항목은 원래 자리에 그대로 남습니다.

## 설치

```sh
curl -fsSL https://raw.githubusercontent.com/hanmilLee/menubar-pill-cover/main/install.sh | bash
```

설치 스크립트는 최신 릴리스를 내려받아 `MenuBarPillCover.app`을 `~/Applications`에 넣고, 로그인할 때 자동으로 실행되도록 LaunchAgent를 등록합니다. 내려받기에 실패하면 Command Line Tools가 설치되어 있는 경우에 한해 `swiftc`로 소스를 직접 빌드합니다. 설치가 끝나면 앱을 바로 실행하고 시스템 설정의 권한 화면을 엽니다.

이어서 필요한 권한 하나를 허용합니다. 권한 화면의 이름은 macOS 버전에 따라 다릅니다.

- macOS 27.3 이상: 시스템 설정 > 개인정보 보호 및 보안 > 시스템 및 앱 보호 기능 오버라이드(영문 macOS에서는 System & App Protection Override)
- 이전 버전: 시스템 설정 > 개인정보 보호 및 보안 > 손쉬운 사용

그 화면에서 MenuBarPillCover를 켭니다. 목록에 없으면 +를 누르고 Cmd+Shift+G를 눌러 `~/Applications`를 입력한 뒤 `MenuBarPillCover.app`을 고릅니다. 켜면 1초 안에 알약이 가려지고, 다시 시작할 필요는 없습니다.

macOS 27.3의 손쉬운 사용 화면에는 화면 읽기 프로그램 같은 보조 기술 앱만 표시됩니다. 손쉬운 사용 API를 쓰는 일반 앱은 시스템 및 앱 보호 기능 오버라이드 화면에서 허용합니다.

업그레이드할 때도 같은 명령을 다시 실행하면 됩니다. 설정값은 그대로 유지됩니다.

## 설정

앱이 실행 중일 때 MenuBarPillCover를 한 번 더 열면 설정 창이 나타납니다. `~/Applications`에서 더블클릭하거나, Spotlight로 찾거나, 터미널에서 `open -a MenuBarPillCover`를 실행하면 됩니다. 앱이 메뉴 막대에 따로 아이콘을 추가하지는 않습니다.

![설정 창](images/settings.ko.png)

- 알약마다 끔, 반투명, 검은색 중 하나를 고릅니다. 반투명은 알약 위에 반투명한 캡슐을 얹어 알약이 희미하게 보이게 합니다. 마이크 알약과 파란색 시스템 및 앱 보호 기능 오버라이드 알약은 항상 목록에 있고, 그 밖의 Live Activity 알약은 macOS에 표시되는 동안 목록에 나타납니다.
- 반투명 진하기는 반투명 캡슐이 얼마나 어두운지를 정합니다.
- 로그인할 때 시작을 켜거나 끄면 `~/Library/LaunchAgents`의 LaunchAgent가 추가되거나 삭제됩니다.
- 권한 줄에는 앱이 메뉴 막대를 읽을 수 있는지가 표시됩니다. 시스템 설정 열기를 누르면 macOS 버전에 맞는 권한 화면이 열립니다.
- 기본값으로 재설정을 누르면 두 알약이 모두 검은색으로, 반투명 진하기가 60%로 돌아갑니다.
- 종료를 누르면 앱을 다시 열거나 다시 로그인할 때까지 앱이 멈춥니다.

바꾼 설정은 1초 안에 적용되고, 앱을 다시 시작할 필요는 없습니다.

## 제거

```sh
curl -fsSL https://raw.githubusercontent.com/hanmilLee/menubar-pill-cover/main/uninstall.sh | bash
```

앱을 종료하고 앱 본체, LaunchAgent, 설정값, 권한 항목을 모두 지웁니다.

## 동작 방식

앱은 0.5초마다 `com.apple.MenuBarAgent`가 손쉬운 사용 API(`AXExtrasMenuBar`)로 공개하는 메뉴 막대 항목을 읽습니다. 그중 알고 있는 식별자가 있으면 그 알약 위치에 테두리 없는 캡슐 창을 정확히 겹쳐 놓습니다. 이 창은 마우스 입력을 받지 않으므로 클릭은 아래에 있는 알약으로 그대로 전달됩니다. 알약이 사라지면 덮개도 함께 사라집니다.

시스템 설정을 바꾸지 않고, 네트워크 요청을 보내지 않으며, 어떤 데이터도 수집하지 않습니다. 요청하는 권한은 손쉬운 사용 API 접근 권한(macOS 27.3에서는 시스템 및 앱 보호 기능 오버라이드) 하나뿐이고, 이 권한은 메뉴 막대 항목의 위치를 읽는 데에만 씁니다.

디스플레이가 여러 대이고 "디스플레이마다 별도의 Spaces 사용"이 켜져 있으면(macOS 기본값) 디스플레이마다 메뉴 막대가 따로 표시됩니다. macOS는 그중 한 곳의 알약 위치만 알려 주므로, 앱은 모든 디스플레이에서 오른쪽 끝으로부터 같은 거리에 덮개를 놓고, 디스플레이 구성이 바뀌면 위치를 다시 계산합니다.

## 지원하는 표시

macOS 27.3, 내장 디스플레이 한 대에서 시험했습니다.

| 표시 | 식별자 접두사 | 기본 스타일 | 확인 여부 |
| --- | --- | --- | --- |
| 마이크 사용 중(주황색 알약, "AV Controls") | `av-module-pill` | black | 확인함 |
| 시스템 및 앱 보호 기능 오버라이드(파란색 알약) | `live-activity-pill-com.apple.accessibility.AXVisualSupportAgent` | black | 확인함 |
| 카메라 사용 중 | `av-module-pill`과 같을 것으로 추정 | black | 확인하지 못함(카메라 표시를 띄울 수 없었음) |
| 화면 기록(시계 오른쪽의 보라색 점) | 없음 | 가릴 수 없음 | 확인함: 손쉬운 사용 항목이 아니라 윈도 서버의 상태 표시 창이어서, 언제 나타나는지 앱이 알 수 없음 |

다른 알약이 보이면 그 알약이 화면에 있는 동안 설정 창에 함께 나타납니다. 식별자는 아래의 `--list`로 확인할 수 있습니다.

## 고급: 터미널에서 설정하기

설정 창은 설정값을 `defaults`에 저장하므로, 터미널에서 같은 키를 바꿔도 되고 그 결과는 설정 창에도 반영됩니다. 대상마다 식별자 접두사와 스타일을 짝지어 둡니다. `black`은 불투명한 캡슐로 알약을 완전히 덮고, `dim`은 반투명한 검은 캡슐을 얹어 알약이 희미하게 보이도록 합니다.

지금 macOS가 보여 주는 항목을 확인하려면 터미널에서 다음 명령을 실행합니다. 이 명령을 쓰려면 터미널 앱에도 같은 권한이 있어야 합니다.

```sh
~/Applications/MenuBarPillCover.app/Contents/MacOS/MenuBarPillCover --list
```

메뉴 막대 항목마다 식별자, 설명, 하위 역할, 적용되는 스타일을 한 줄씩 출력합니다. 스타일이 `-`이면 가리지 않는 항목입니다.

대상을 바꾸려면 목록 전체를 다시 씁니다. 실행 중인 앱이 1초 안에 바뀐 값을 읽습니다.

```sh
defaults write io.github.hanmillee.menubar-pill-cover targets -dict \
  av-module-pill black \
  live-activity-pill-com.apple.accessibility.AXVisualSupportAgent dim
defaults write io.github.hanmillee.menubar-pill-cover dimOpacity -float 0.6   # 선택 사항, 0에서 1 사이
```

여기서 추가한 접두사도 설정 창에 한 줄로 나타납니다. `defaults delete io.github.hanmillee.menubar-pill-cover targets`를 실행하면 기본값으로 재설정을 누른 것처럼 기본 목록으로 돌아갑니다. 기본 목록은 `Sources/main.swift` 맨 위에도 적혀 있습니다.

## 한계

- 화면에서 알약을 가릴 뿐입니다. 표시 자체는 그대로 있고, macOS는 마이크가 사용 중이라는 사실을 계속 알고 있습니다.
- macOS 27.3에서만 시험했습니다. 알약은 공개되지 않은 시스템 UI이므로, OS가 업데이트되면서 이름이 바뀌거나 접근할 수 없게 되면 이 앱도 동작하지 않을 수 있습니다.
- 두 번째 디스플레이의 덮개 위치는 시스템에서 읽은 값이 아니라 계산한 값입니다. macOS가 위치를 하나만 알려 주기 때문입니다. 두 번째 디스플레이에서는 시험하지 못했습니다.
- 메뉴 막대 자동 숨기기를 켜 두어도 덮개는 알약 위치에 그대로 그려집니다.
- 앱은 ad-hoc 서명만 되어 있습니다. 업데이트한 뒤 macOS가 새 앱으로 인식할 수 있으니, 덮개가 나타나지 않으면 권한 스위치를 껐다가 다시 켜 주세요.

## 자주 묻는 질문

### 마이크 표시를 끄는지 여부
꺼지지 않습니다. 표시 기능은 계속 동작하고, macOS도 어떤 앱이 마이크를 쓰는지 계속 기록합니다. 알약이 화면에 보이지 않을 뿐입니다.

### YellowDot 대안으로 쓸 수 있는지 여부
같은 문제를 해결합니다. YellowDot이 쓰던 어둡게 만드는 방식은 macOS 26.1부터 동작하지 않습니다. 이 앱은 창으로 알약을 덮는 다른 방식을 쓰고, macOS 27.3에서 동작합니다.

### 데이터 처리
사용자 데이터를 다루지 않습니다. 네트워크 코드가 없고, 손쉬운 사용 권한이 아직 없을 때 시스템 로그에 한 줄을 남기는 것 말고는 기록도 남기지 않습니다. 앱이 쓰는 파일은 자체 설정값과, 로그인할 때 시작을 켰을 때의 LaunchAgent 파일뿐입니다.

### 지원하는 macOS 버전
macOS 13 이상에서 실행되지만 시험한 버전은 macOS 27.3뿐이고, 다른 버전에서는 알약 이름이 다를 수 있습니다. 빌드는 유니버설 바이너리입니다. Apple Silicon에서 시험했고, Intel용 바이너리는 Intel Mac이 아닌 Rosetta에서만 확인했습니다.

### 권한이 필요한 이유
알약의 위치는 손쉬운 사용 API로만 읽을 수 있고, macOS 27.3에서는 이 권한이 시스템 및 앱 보호 기능 오버라이드 화면에 있습니다(이전 버전은 손쉬운 사용). 앱은 위치만 읽고, 클릭이나 입력을 하지 않으며 창 내용도 읽지 않습니다.

## 직접 빌드

```sh
./build.sh
```

Xcode Command Line Tools가 필요합니다. 빌드하면 `build/MenuBarPillCover.app`(arm64와 x86_64 유니버설, ad-hoc 서명)과 `build/MenuBarPillCover.zip`이 만들어집니다.

## 라이선스

MIT
