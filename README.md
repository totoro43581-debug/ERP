# HOHO ERP · 개발 환경

두 Windows 기기에서 각각 한 번만 설정합니다. Android Studio와 Codex 앱에서 동일한 로컬 폴더를 여세요. ZIP 압축 해제본과 클라우드 동기화 폴더는 작업용으로 쓰지 않습니다.

1. Git, Chrome, [Flutter 3.50.3 stable](https://docs.flutter.dev/install/archive)을 설치합니다. 터미널에서 flutter --version, git --version을 확인하세요. Android Studio의 Flutter 플러그인에 각 PC의 SDK 루트를 설정합니다.
2. PowerShell에서 아래를 실행합니다. 기존 폴더가 있으면 덮어쓰지 말고 git status, git remote -v, git branch --show-current를 확인합니다.

~~~powershell
git clone -b codex/hoho-supabase https://github.com/totoro43581-debug/hoho_flutter.git "$HOME\hoho-erp"
cd "$HOME\hoho-erp"
.\dev.cmd
~~~

PATH에 Flutter가 없다면 프로젝트 루트에 flutter.local.cmd를 만들고 아래 한 줄의 경로를 해당 PC에 맞추세요. 이 파일은 Git에서 제외됩니다.

~~~bat
set "PATH=E:\flutter_windows_3.50.3-stable\flutter\bin;%PATH%"
~~~

dev.cmd는 버전, 의존성, 정적 분석과 테스트를 확인한 후 Chrome을 엽니다. 이후 Android Studio에서 lib/main.dart와 Chrome을 선택해 실행해도 됩니다. 코드 편집 중 터미널에서 r은 새로고침, R은 앱 재시작, q는 종료입니다.

## 기기 전환

작업 시작 전 git status -sb로 미저장 변경을 확인하고, 깨끗하면 git pull --ff-only 후 .\dev.cmd를 실행합니다. 종료 전 git diff를 검토하고 변경한 경로만 스테이징합니다.

~~~powershell
git add -- lib test
git diff --cached
git commit -m "접수 화면 변경"
git push
git status -sb
~~~

예시 경로와 커밋 메시지는 실제 작업에 맞추세요. push 성공 후 다른 기기에서 pull합니다. 두 기기에서 동시 수정 시 각자 git switch -c feature/기능명 으로 분기하고 git push -u origin HEAD 후 개발 브랜치로 PR을 만듭니다. 강제 푸시나 reset으로 충돌을 덮어쓰지 마세요. PC별 로그인 세션과 작성 중인 폼은 동기화되지 않습니다.

[공유 DB와 로그인 검증](docs/SUPABASE.md)
