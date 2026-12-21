# Aurum Chess

기물을 한 손으로 집어 옮기듯 드래그하고, 비숍의 눈높이까지 카메라를 낮춰 보세요. Godot 4.7.2로 만든 한국어 3D 체스입니다. 한 컴퓨터에서 번갈아 두거나 같은 네트워크의 친구와 대국할 수 있습니다.

[Windows와 Linux 다운로드](https://github.com/minjun0629/MH/releases/tag/aurum-chess-v2.0.0) · [22초 플레이 영상](https://raw.githubusercontent.com/minjun0629/MH/aurum-chess-v2.0.0-files/Aurum-Chess-Gameplay.mp4)

![선택한 폰과 이동 가능한 칸, 대국 시계와 기보가 표시된 체스판](media/Play.jpg)

## 바로 시작하기

- **Windows x86-64**에서는 압축을 풀고 `AurumChess.exe`를 실행하세요. `AurumChess.pck`를 실행 파일과 같은 폴더에 두세요.
- **Linux x86-64**에서는 압축을 푼 폴더에서 `./AurumChess.x86_64`를 실행하세요. 실행 권한이 사라졌다면 `chmod +x AurumChess.x86_64`로 복구할 수 있습니다.
- **Godot 편집기**에서는 이 폴더의 `project.godot`을 가져오고 리소스 변환이 끝나면 F5를 누르세요. `main.tscn`을 열면 시작 배치를 3D 편집기에서 확인할 수 있습니다. 한글 글꼴, 3D 모델, 음원은 프로젝트에 들어 있습니다.

OpenGL 3.3을 지원하는 그래픽 환경을 권장합니다. 메인 화면 오른쪽 아래에서 **달빛 서재**, **노을빛 월넛**, **자수정 홀**을 전환합니다. 설정에서 그래픽 품질, 소리, 애니메이션, 제한 시간, 로컬 대국 자동 반전을 바꿀 수 있습니다.

## 둘이서 대국하기

한 컴퓨터에서는 **로컬 대국**을 선택합니다. 백이 먼저 두고 매 수 차례를 바꿉니다. 로컬 대국에서는 메뉴를 열거나 기보를 복기하는 동안 시간이 멈춥니다.

두 컴퓨터에서는 같은 버전을 실행합니다.

1. 백이 **네트워크 대국 → 방 만들기**에서 한 사람당 시간을 고르고 **방 열기**를 누릅니다.
2. 흑이 **네트워크 대국 → 참가하기 → 방 찾기**에서 친구의 호스트 주소를 선택합니다.
3. 방이 보이지 않으면 흑이 호스트 화면에 나온 IP를 입력하고 **대국 참가**를 누릅니다. 한 컴퓨터에서 두 창으로 시험할 때는 `127.0.0.1`을 사용합니다.

대국에는 UDP 24680, 선택 기능인 근거리 방 찾기에는 UDP 24681을 사용합니다. 방 검색은 호스트가 참가를 기다리는 동안만 동작합니다. 공유기의 기기 간 격리나 방화벽이 검색을 막을 수 있습니다. 신뢰할 수 있는 로컬 네트워크용이며 공개 매칭, 중계 서버, 사용자 인증, 끊긴 판 재접속은 제공하지 않습니다.

네트워크 대국 중에는 메뉴를 열어도 시간이 흐릅니다. 상대가 나가면 마지막 국면을 복기하고 기보를 복사할 수 있습니다. 대국이 끝나면 두 사람이 동의해 다시 둘 수 있습니다.

![기물을 따라가는 근접 시점에서 본 백 비숍과 흑 나이트](media/Close.jpg)

## 조작

| 조작 | 기능 |
| --- | --- |
| 왼쪽 클릭 두 번 또는 드래그 | 기물과 목적지를 선택해 이동 |
| 오른쪽 버튼 드래그 | 체스판 주위를 자유롭게 회전 |
| 가운데 버튼 드래그 | 카메라 위치 이동 |
| 마우스 휠 또는 `+` / `-` | 확대와 축소 |
| `R` / `V` / `T` | 기본 입체 시점 복원 / 정면 / 탑뷰 |
| `C` | 선택한 기물 또는 마지막 수를 따라가는 근접 시점 |
| `F` / `Tab` | 반대편에서 보기 / 화면 요소 숨기기 |
| `H` | 기보 열기와 닫기 |
| `←` / `→` | 복기 중 이전 수와 다음 수 보기 |
| `Ctrl+Z` | 로컬 대국에서 한 수 무르기 |
| `Esc` | 선택 취소, 대국 메뉴 또는 이전 화면 |
| `M` / `F11` | 소리 켜기와 끄기 / 전체 화면 |

민트색 원은 이동할 수 있는 빈 칸이고 붉은 테두리는 잡을 수 있는 기물입니다. 로컬 대국이나 끝난 판의 기보에서 수를 클릭하면 해당 국면으로 돌아갑니다. **기보 복사**는 표준 대수 기보법(SAN)으로 수순을 복사합니다.

## 규칙과 도감

캐슬링은 킹을 룩 방향으로 두 칸 옮겨 실행합니다. 앙파상과 네 가지 폰 승격을 지원합니다. 체크메이트, 스테일메이트, 기물 부족을 판정하고 같은 국면이 세 번 나오거나 50수 규칙이 충족되면 자동으로 무승부 처리합니다. 시간은 무제한 또는 각자 3분, 5분, 10분, 15분 중 선택하며 추가 시간은 없습니다.

**기물 도감**에서 드래그와 휠로 기물을 살펴보고 `←`와 `→`로 기물을 바꿉니다. `Space`를 누르면 빈 판에서의 이동 범위가 표시됩니다.

![나이트의 입체 모델과 이동 방법을 보여 주는 도감](media/Knight.jpg)

## 개발과 테스트

이 폴더에서 Godot 4.7.2로 아래 명령을 실행합니다. 네트워크 검사 두 개는 같은 포트를 사용하므로 순서대로 실행합니다.

```sh
godot --headless --import
godot --headless --quit-after 8
godot --headless -s test.gd -- deep
godot --headless -s tests/interaction.gd
godot --headless -s tests/network.gd
godot --headless -s tests/rooms.gd
```

- `test.gd`는 기보와 특수 이동, 무승부, 되돌리기를 확인합니다. `-- deep`을 붙이면 시작 위치에서 4플라이까지 197,281개 진행을 확인합니다.
- `tests/interaction.gd`는 실제 입력 이벤트, 카메라, 도감, 승격과 기물 배치를 검사합니다. 표시 장치가 있는 환경에서는 `--headless`를 빼고 렌더링 창에서도 실행할 수 있습니다.
- `tests/network.gd`와 `tests/rooms.gd`는 각각 규칙 동기화와 전체 게임 화면을 두 개의 독립된 멀티플레이 루트에서 검사합니다. 네트워크 검사는 로컬 루프백으로 진행합니다.

동일 버전의 Godot 내보내기 템플릿을 설치한 후 다음 명령으로 데스크톱 배포판을 만듭니다.

```sh
mkdir -p build/linux build/windows
godot --headless --export-release Linux build/linux/AurumChess.x86_64
godot --headless --export-release "Windows Desktop" build/windows/AurumChess.exe
```

`rules.gd`가 체스 규칙을, `scripts/session.gd`가 호스트의 수 검증과 시계 동기화를 담당합니다. `scripts/atelier.gd`, `scripts/salon.gd`와 `shaders/`는 3D 장면을 구성합니다. `ui/`에는 화면과 버튼이 있습니다. 소프트웨어 렌더러에서는 기물이나 카메라가 정지한 동안 마지막 3D 프레임을 재사용합니다.

`tools/`는 포함된 에셋을 다시 만들기 위한 선택 도구입니다. 기물에는 Blender 4.3과 `tools/carve.py`를, 재질과 소리에는 Python, NumPy, SciPy, Pillow, FFmpeg와 `tools/finish.py`, `tools/foley.py`를 사용했습니다.

[Godot Engine](https://godotengine.org/license/)은 MIT 라이선스로 배포됩니다. [Pretendard](assets/type/Pretendard-OFL.txt)와 [Cinzel](assets/type/Cinzel-OFL.txt)은 SIL Open Font License 1.1을 따릅니다. 데스크톱 배포판의 `licenses` 폴더에 엔진과 글꼴의 고지문을 포함했습니다.
