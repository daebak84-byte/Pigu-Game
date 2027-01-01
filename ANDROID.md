# 열혈피구 강예준 안드로이드 설치판

배포용 개인 키는 본인 PC에서만 관리한다. GitHub 저장소, Actions, 메신저에 키나 비밀번호를 올리지 않는다. 게임 실행에는 인터넷 연결이 필요 없다.

## 빌드

1. GitHub Actions의 Mountain Story에서 main을 선택해 Run workflow를 누른다. 새 버전을 만들 때는 이전 작업을 재실행하지 말고 새 실행을 시작한다. 실행 번호로 버전 코드가 증가한다.
2. 결과물 Android-unsigned를 14일 이내에 받아 압축을 푼다. 서명 전 파일은 휴대폰에 설치할 수 없다.
3. 본인 PC에 JDK와 Android SDK Build Tools 35 이상을 준비한다. Bash에서 keytool, aapt, zipalign, apksigner가 실행되도록 PATH를 지정한다.

## 처음 한 번만

이미 설치판을 서명한 키가 있으면 그 키를 계속 사용한다. 새로 시작할 때만 저장소 밖에서 다음 명령으로 키를 만든다. 비밀번호는 도구가 물어볼 때 입력한다. 키와 비밀번호는 분리해 안전하게 백업한다. 키를 분실하면 기존 앱을 같은 방식으로 업데이트할 수 없다.

```bash
mkdir -p "$HOME/.pigu"
keytool -genkeypair -storetype PKCS12 -keystore "$HOME/.pigu/release.p12" -alias pigu -keyalg RSA -keysize 3072 -validity 15000
bash sign-android.sh Yejun-2.1.3-unsigned.apk "$HOME/.pigu/release.p12" pigu first
```

파일명과 숫자는 예시다. 실제 다운로드 파일명을 쓴다. 서명된 Yejun-숫자.apk를 설치하고 다음 업데이트 비교용으로 보관한다. first는 설치판 최초 서명에만 쓴다.

## 다음 버전부터

```bash
bash sign-android.sh Yejun-2.1.4-unsigned.apk "$HOME/.pigu/release.p12" pigu Yejun-1003.apk
```

마지막 인자는 직전에 배포한 서명된 APK다. 앱 ID, 버전 증가, 인증서 일치 여부를 검사한다. 통과하면 새 APK를 같은 기기와 사용자 프로필에서 열어 업데이트를 누른다. 설치 충돌이 뜨면 기존 앱을 지우지 말고 서명과 버전을 확인한다.

고정 ID는 `io.github.daebak84byte.pigustory.stable`이다. 2.0과 2.0.1 테스트판은 ID와 서명이 달라 기록이 자동으로 넘어오지 않는다. 저장 파일 `user://king_hand_2.cfg`와 `.bak`는 앱 내부에 있다. 기존 stage, seen, quiet 필드의 의미를 유지하고 형식이 바뀌면 이전 파일을 읽는 변환 절차를 먼저 추가한다. 앱 삭제나 데이터 초기화 시 두 파일 모두 사라진다.

Actions의 Android save upgrade check는 별도 시험 ID와 일회용 인증서를 사용해 두 버전을 덮어쓰고 두 파일을 비교한다. 실제 배포 전에는 별도 테스트 기기에서 이전 서명판을 설치하고 훈련을 마친 뒤 새 서명판으로 업데이트해 장비, 지도, 소리가 유지되는지 확인한다.
