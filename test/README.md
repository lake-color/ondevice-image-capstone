# 테스트

평가 기준에 해당하는 동작과 전체 화면 흐름만 확인합니다. 명령은 프로젝트 루트에서 실행합니다.

## 단위·위젯 테스트 (12개)

```sh
fvm flutter test
```

- `unit/`: 이력 저장·재시작 후 유지·삭제, 사진 경로 미저장, 임시 사본 삭제
- `widget/`: 사진 선택과 표시, 선택 취소, 권한 거부 안내, 인식 불가 안내, 공유, 이력 삭제, 전체 흐름
- `support/`: 테스트 대역. 실제 OCR·분류 대신 정해진 결과를 돌려줍니다.

## 기기 테스트

기기나 에뮬레이터가 필요하며, 실제 모델로 분류와 처리 시간을 확인합니다.

```sh
fvm flutter drive --driver=test/integration/driver.dart --target=test/integration/classification_device.dart -d <device-id>
fvm flutter drive --profile --driver=test/integration/driver.dart --target=test/integration/processing_time_device.dart -d <device-id>
```

처리 시간은 출력의 `TIMING` 줄에 나옵니다.
