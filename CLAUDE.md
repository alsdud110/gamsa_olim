# 감사올림: Claude Code 작업 안내

하루 감사 세 가지를 적으면 휴대폰 안의 AI가 함께 읽고 어울리는 성경 구절 하나를 골라 주는 Flutter 앱(Android · iOS). 서버, 로그인, 외부 AI API가 없고 인터넷 없이 돈다. 상태: 개발 중, 출시 전.

- 번들 ID와 패키지: `com.gamsaolim.app` · 휴대폰에 보이는 이름: 감사올림 · 스토어 이름: 감사올림: AI가 오늘의 말씀을 찾아주는 감사일기
- 구조와 구절 데이터 만드는 법은 `README.md`에 있다. 이 파일은 작업할 때 지킬 것을 적는다.

## 일하는 방식

- 답변, 진행 설명, 짧은 중간 메시지까지 모두 한국어로, 짧고 쉬운 말로 쓴다.
- 시킨 것만 한다. 범위를 넓게 짐작하지 않는다.
- **앱 빌드와 실행은 시킬 때만 한다.** 고친 뒤에는 `flutter analyze`(0건)와 `flutter test`(전부 통과)로 확인하고, 빌드하지 않았다고 알린다.
- **커밋과 푸시는 시킬 때만 한다.** 커밋 메시지는 한국어.
- 커밋 전에 `git config user.email`이 `git log`의 작성자 메일과 같은지 본다. 다르면 이 저장소에만(`--local`) 맞춘다. 저장소가 공개라 회사 메일을 쓰지 않는다.
- 저장소에는 앱에 쓰는 것만 올린다. AI 모델 파일, 사진 원본(`art/`), 서명 키는 올리지 않는다.
- 직접 확인하지 않은 것을 됐다고 말하지 않는다.
- 올인바이블(easy_bible_app) 등 다른 앱의 폴더는 고치지 않는다.

## 처음 받은 컴퓨터에서

```sh
sh tool/get_model.sh   # AI 모델 받기(약 165MB). 컴퓨터마다 한 번. 로그인 필요 없음
flutter pub get
```

`assets/model/embeddinggemma-2-text-270m.litertlm`이 없으면 앱은 켜지지만 AI 추천이 되지 않는다. 실행하라는 말을 들으면 이 파일이 있는지 먼저 본다.

## 실행과 AI 확인

| 기기 | AI 추천 |
|---|---|
| 아이폰, Apple Silicon 맥의 iOS 시뮬레이터 | 지원됨. **아직 확인 전** |
| Android arm64 휴대폰, Apple Silicon 맥의 Android 에뮬레이터(arm64) | 지원됨. **아직 확인 전** |
| Windows나 인텔 맥의 Android 에뮬레이터(x86_64) | 안 됨. 모델을 열면 앱이 꺼져서 코드로 막아 두었다 |

- 확인 방법: 감사 세 가지를 적고 "감사 올리기"를 누른다. "이번에는 감사를 읽지 못해서, 누구나 읽기 좋은 말씀을 가져왔어요."가 나오면 AI가 돌지 않은 것이다.
- 모델을 열다가 앱이 두 번 꺼지면 `CrashGuard`가 7일 동안 다시 시도하지 않는다. 고친 뒤 다시 볼 때는 앱을 지우고 새로 설치한다.
- 첫 실행 때 모델을 앱 폴더로 옮기느라 시간이 걸릴 수 있다. 화면이 멈추면 안 된다.
- iOS는 15.0 이상. 실제 아이폰에 설치하려면 Xcode에서 서명 팀을 골라야 한다(아직 지정 안 함).
- Android는 11(API 30) 이상, arm64 전용.

## 꼭 지킬 것

- **말씀을 AI가 지어내지 않는다.** 구절은 `assets/verses.json`(개역한글)에서만 고른다. 본문을 손으로 고치지 않는다.
- 감사와 기도는 기기 밖으로 보내지 않는다.
- 위기 신호를 가려내는 안전장치(`data/guards.json`, `lib/engine/engine.dart`, `lib/screens/support.dart`)를 약하게 만들지 않는다. 모델이 없어도 위기 단어는 잡아야 한다.
- 추천 규칙은 `tool/engine.mjs`·`tool/safety.mjs`와 `lib/engine/engine.dart`가 같아야 한다. `test/engine_test.dart`가 둘의 결과를 비교한다.
- 앱에는 LiteRT 임베딩만 쓴다. 실험용 ONNX 값과 섞지 않는다. 내보내기는 `node safe_eval.mjs gratitudes lite --export`.
- `lib/engine/embedder_device.dart`에서 Android는 모델을 직접 복사한다. 패키지의 `modelFromAsset`으로 되돌리면 첫 실행 때 1분 넘게 멈춘다.

## 화면

- 탭은 오늘, 기록 둘. 온보딩은 없다. 켜면 바로 감사를 적는 화면이 나온다. 복잡하게 늘리지 않는다.
- 버튼은 "감사 올리기". 기록 화면의 제목은 오늘이면 "오늘의 감사", 지난 날이면 "이날의 감사".
- `flutter/material.dart` 대신 `package:material_ui/material_ui.dart`를 쓴다.
- 색, 간격, 글꼴은 `lib/theme/tokens.dart`의 토큰만 쓴다. 간격은 4의 배수.
- 배경은 따뜻한 필름 사진(`lib/theme/photo.dart`, `assets/photo/`). 도형이나 그라데이션으로 바꾸지 않는다. 오늘 화면은 시간대와 날짜로, 말씀 화면은 구절의 주제로 고른다.
- 사진 위 글자는 대비 4.5:1 이상(`test/data_test.dart`가 검사). 글자가 풍경과 겹치지 않게 말씀 아래에 `AppSize.verseGap`을 둔다.
- 사진을 더할 때는 원본을 `art/today_이름.png`(가로) 또는 `art/verse_이름.png`(세로)로 두고 `node tool/photos.mjs`를 돌린 뒤, 나온 줄을 `Photo`에 넣는다. ffmpeg가 필요하다. 원본은 저장소에 없다.
- 문구는 해요체. 낱말 중간에서 줄이 바뀌지 않게 `FlowText`나 `.keepAll`을 쓴다. 글자를 2배로 키워도 깨지지 않아야 한다.

## 출시 전에 할 일

- [ ] 실제 기기에서 AI 추천이 되는지, 속도는 어떤지 확인
- [ ] 구절 선정, 해설, 묵상 질문을 목회자나 신학 전공자가 검수 (`docs/verse_review.md`)
- [ ] Android 출시 서명 키. 지금은 release도 디버그 키로 서명한다
- [ ] iOS 서명 팀 지정
- [ ] 앱 용량(APK 213MB)이 스토어 제한에 걸리지 않는지 확인
- [ ] 개인정보 처리방침, 스토어 자료
