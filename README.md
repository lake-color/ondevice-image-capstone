# 온디바이스 사진 분석 앱

사진을 카메라나 갤러리로 가져와 기기 안에서 글자를 인식하거나 사물을 분류하는 Flutter 앱입니다.
결과는 로컬 이력에 저장하고 OS 공유 시트로 전달하며, 원본 사진은 저장하지 않습니다.

기능 설명, 처리 시간 측정값, 검증 결과, 스크린샷 등 제출용 상세 내용은
[MP3 제출물 README](docs/submission/MP3/README.md)에 있습니다.

## 단계 구성

| 단계 | 기능 |
|---|---|
| MP1 | 카메라·갤러리 입력, 권한 요청과 거부 안내 |
| MP2 | 온디바이스 텍스트 인식(ML Kit)과 사물 분류(MobileNetV3), 처리 시간, 인식 불가 안내 |
| MP3 | 로컬 분석 이력(저장·목록·삭제), OS 공유 시트, 원본 사진 미저장 |

## 기술 스택

- Flutter 3.47.5 · Dart 3.13.4 (FVM), Android API 26+ · iOS 15.5+
- 사진 입력 `image_picker`, 설정 이동 `app_settings`
- 텍스트 인식 `google_mlkit_text_recognition`(한국어 모델), 사물 분류 `tflite_flutter` + MobileNetV3 Small
- 이력 저장 `path_provider`(JSON 파일), 공유 `share_plus`

## 프로젝트 구조

```text
lib/
  app/       서비스 연결, 라우팅, 테마
  page/      시작, 사진 선택, 분석 중, 결과, 이력 화면
  service/   이미지 입력, 분석 분기, OCR, 사물 분류, 공유
  domain/    분석 결과, 이력 항목, 예외
  data/      이력 상태 관리와 파일 입출력
assets/      분류 모델·라벨, 앱 이미지
test/        단위·위젯 테스트, 기기 테스트
docs/        진행 현황, 기술 문서, 단계별 제출물(MP1~MP3)
```

## 실행

```sh
fvm flutter pub get
fvm flutter run
```

검증:

```sh
fvm flutter analyze
fvm flutter test
fvm flutter build apk --debug
```

PATH의 `flutter`가 다른 버전이면 `pub get`이 실패하므로 `fvm flutter`를 씁니다.
기기 테스트 명령은 [테스트 안내](test/README.md)에 있습니다.

## 문서

- [진행 현황](docs/STATUS.md): 검증 기록과 남은 작업
- [아키텍처](docs/technical/ARCHITECTURE.md), [사물 분류 모델](docs/technical/IMAGE_CLASSIFICATION.md)
- [개인정보 처리](docs/submission/MP3/PRIVACY.md): 저장하는 것과 저장하지 않는 것
