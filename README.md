# 감사올림 (Gamsa Olim)

세 가지 감사, 한 구절의 말씀.

하루에 감사한 일 세 가지를 적으면, 셋을 함께 읽고 어울리는 성경 구절 하나를 찾아 주는 Flutter 앱(Android · iOS)입니다.
서버도 로그인도 없습니다. 말씀을 고르는 일은 휴대폰 안의 모델이 하고, 구절은 지어내지 않고 `assets/verses.json`에서만 고릅니다.

## 실행

```sh
sh tool/get_model.sh   # 모델 받기 (약 165MB, 저장소에는 없음)
flutter pub get
flutter run            # Android 11 이상 arm64, iOS 15 이상 실기기
```

모델이 없으면 앱은 열리지만 감사 내용을 읽지 못하고, 누구에게나 무난한 구절을 대신 보여 줍니다.

## 구조

| 위치 | 내용 |
|---|---|
| `lib/engine/` | 추천 엔진, 힘든 날 안전장치, 온디바이스 모델 연결 |
| `lib/data/` | 하루 기록과 로컬 저장, 백업 |
| `lib/screens/`, `lib/ui/`, `lib/theme/` | 화면, 모션, 글꼴과 절기 색 |
| `data/` | 구절 원본, 학습·평가 문장 |
| `tool/` | 구절 데이터 만들기, 학습, 평가, 엔진 내보내기 |
| `docs/verse_review.md` | 목회자·신학 전공자 검수표 |

구절을 고치면 `tool/`에서 `npm install` 후 차례로 실행합니다.

```sh
node build_verses.mjs
node safe_eval.mjs gratitudes lite --export
```

앱의 모델(LiteRT)은 실험용 ONNX 모델과 값이 달라서, 앱으로 내보낼 때는 반드시 `lite`를 씁니다.
새 문장을 넣으면 `tool/device_embed.dart`로 임베딩을 먼저 계산해야 합니다.

## 아직 안 된 것

- 구절 선정, 해설, 묵상 질문은 AI가 초안을 썼고 검수 전입니다.
- 학습·평가 문장도 AI가 썼습니다. 실제 감사 문장으로 다시 재야 합니다.

## 출처

- 성경 본문: 『성경전서 개역한글판』(대한성서공회)
- 모델: EmbeddingGemma 2 (Google, Apache 2.0)
- 글꼴: Pretendard, 나눔명조 (SIL OFL 1.1)
