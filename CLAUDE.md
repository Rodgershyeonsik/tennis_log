# tennis_log

테니스 게임일지 앱. 게임 후 기록을 쌓고, 기술·상황별로 조회·집계해서 플레이 스타일과 약점을 파악하고 레슨·전술에 활용하는 것이 목적이다.

이 문서는 **모든 작업에 공통으로 적용되는 규칙과 현재 데이터 모델**이다. 기능별 요구사항은 `docs/specs/` 아래의 명세 문서에 있다.

## 작업 방식

- 기능 명세를 받으면 바로 코드를 쓰지 말고, 먼저 **구현 계획(변경할 파일, 테이블 변경, 화면, 작업 순서)을 요약해서 보여주고 확인을 받은 뒤** 진행한다.
- 명세의 구현 단계 순서대로 진행하고, 각 단계가 끝날 때마다 무엇을 만들었는지와 확인 방법을 짧게 알린다.
- **명세에 없는 기존 기능은 수정하지 않는다.** 수정이 필요해 보이면 먼저 물어본다.
- 새 패키지가 필요하면 **추가하기 전에 이유와 함께 먼저 물어본다.**
- 패키지 API는 버전에 따라 다를 수 있으므로, 설정이나 문법이 확실하지 않으면 해당 패키지의 공식 문서를 확인한다.
- 데이터 모델을 바꾸면 **이 문서의 "데이터 모델" 섹션도 함께 갱신**하고, 기능이 완성되면 "구현 현황" 섹션을 갱신한다.

## 플랫폼과 환경

- 실사용은 **Android**, 개발 중에는 **웹(Chrome) 빌드**로 확인한다. 두 플랫폼 모두에서 동작해야 한다.
- 데이터는 **로컬 저장만** 한다. 서버, 로그인, 동기화 없음.
- 웹 개발 중 데이터와 Android 실기기 데이터는 서로 별개다.
- UI 문구는 모두 **한국어**.
- 날짜 표시는 `intl` 없이 직접 포맷한다. 긴 형식 `2026년 10월 9일 금요일`(작성 화면 일시), 짧은 형식 `26/9/22 금`(목록), 시각 `18:00`. (`lib/ui/core/formatters.dart`. `flutter_localizations`가 intl을 끌고 오지만 날짜·시간 표기는 계속 직접 만든다.)

## 기술 스택

| 패키지                                                                    | 용도                                                                                                                           |
| ------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `flutter_riverpod` 3.x + `riverpod_annotation` 4.x + `riverpod_generator` | 상태 관리. 코드 생성 방식(`@riverpod`) 사용                                                                                    |
| `go_router`                                                               | 라우팅                                                                                                                         |
| `drift` + `drift_flutter` (+ `drift_dev`)                                 | 로컬 SQLite DB. Android와 웹 모두 지원                                                                                         |
| `freezed` 4.x (+ `freezed_annotation`)                                    | 화면 상태 등 불변 모델                                                                                                         |
| `json_serializable` (+ `json_annotation`)                                 | 현재 미사용. 추후 백업/내보내기용                                                                                              |
| `build_runner`                                                            | drift, freezed, riverpod 코드 생성                                                                                             |
| `flutter_localizations` (Flutter SDK)                                     | 날짜 선택기 등 Material이 직접 그리는 문구의 한국어 표기. 지원 로케일은 한국어 하나뿐이라 기기 언어와 무관하게 한국어로 나온다 |

주의:

- `riverpod_generator`는 설치된 `riverpod_annotation`과 호환되는 버전을 사용한다. (최초 설치 시 누락되어 있었음)
- **freezed 4.x 문법**을 따른다. (3.x와 클래스 선언 방식이 다르다)
- **freezed 모델에 getter를 두려면 `const X._();` private 생성자를 함께 선언해야 한다.** 없으면 `Getters require a MyClass._() constructor`로 코드 생성이 실패한다.
- **drift 웹 설정**: `drift_flutter`의 웹 옵션을 사용하고, 웹에 필요한 파일(sqlite3 wasm, drift worker)을 `web/` 폴더에 둔다. drift 공식 문서의 웹 설정 가이드를 따른다.
- 생성 코드(`*.g.dart`, `*.freezed.dart`)는 `dart run build_runner build`로 만든다.
- **`@riverpod`로는 drift 생성 클래스(`Memo`, `Game`, `Place`, `Cue` 등)를 프로바이더 반환 타입에 쓸 수 없다.** 그 클래스들이 `app_database.g.dart`의 part 안에 선언돼 있어서 `riverpod_generator`가 `InvalidTypeException`으로 실패한다(typedef로 감싸도 같다). 이런 조회 프로바이더는 `StreamProvider`/`FutureProvider`로 **손으로 선언한다** — 예: `ui/journal/entry/entry_providers.dart`. freezed 모델은 문제없다. 손으로 선언하면 `@riverpod`와 달리 **autoDispose가 기본이 아니다.** DB를 한 번 읽는 `FutureProvider`에는 `.autoDispose`를 붙인다. 안 붙이면 앱이 켜져 있는 동안 처음 읽은 값이 그대로 남는다.
- riverpod 3에는 `AsyncValue.valueOrNull`이 없다. 값이 nullable인 `.value`를 쓴다.
- **화면이 사라진 뒤에는 Notifier에서 `ref`를 쓸 수 없다**(`UnmountedRefException`). 떠날 때의 저장이나 스낵바의 실행 취소처럼 나간 뒤에도 도는 코드가 있으면, 리포지토리를 build에서 받아 둔다(`JournalEntryNotifier`). 안 그러면 화면에 아무 표시 없이 저장이 빠진다.
- **`SnackBar`에 `action`이 있으면 `persist`가 기본 `true`가 되어 `duration`을 무시한다.** 시간이 지나면 저절로 닫히게 하려면 `persist: false`를 함께 넘긴다.

## 폴더 구조

```
lib/
  main.dart
  app/              라우터, 테마, 하단 탭 셸 (탭 목록은 app_tabs.dart 한곳에서 정의)
  data/
    db/             drift DB, 테이블, 시드, 마이그레이션
    repositories/   세션, 메모, 태그, 장소, 큐. 테이블 단위 읽기·쓰기. 모든 기능이 공유
                    search_repository.dart: 조회 쿼리(여러 테이블을 묶어 읽기 전용으로 조회)
  domain/
    tagging/        자동 태그 엔진 (AutoTagger, TagDictionary, AutoTagResult)
    models/         여러 기능이 같이 쓰는 모델 (freezed), 시간 계산
    use_cases/      여러 리포지토리에 걸친 규칙 하나를 실행하는 작업 (저장 시 자동 태그 적용 AutoTagApplier)
    search/         SearchFilter, 범위(기간) 계산, 태그 자손 포함, 필터 매칭, 집계. 순수 Dart
  ui/
    core/           날짜 포맷(formatters), enum 한국어 표기(labels)
      widgets/      칩 그룹, 분할 버튼, 스테퍼 등 공용 위젯
    home/
    journal/        화면, 하단 시트, 위젯, notifier만 (entry/ 작성, review/ 태그·평가 확인)
    search/         조회 탭: 화면, 필터·장소 선택 시트, 세션 상세 시트(읽기 전용), notifier
    (stats/, tags/ ...)
test/               lib/와 같은 구조 (support/는 테스트 공용 헬퍼)
docs/specs/         기능별 명세
```

- 기능(화면)끼리는 서로 import하지 않는다. 둘 이상의 화면이 쓰는 것은 `data/`, `domain/`, `ui/core/`로 올린다.

## 코드 작성 원칙

- 화면 상태는 freezed 모델 + Riverpod Notifier로 관리하고, **위젯에 DB 접근 코드를 두지 않는다.** DB 접근은 리포지토리를 통한다.
- 하단 시트, 칩 그룹, 분할 버튼, 스테퍼 등 반복되는 UI는 재사용 위젯으로 분리한다.
- UI와 무관한 로직(자동 태그 등)은 순수 Dart 클래스로 만들고 단위 테스트를 작성한다.

## UI 규칙

앱 전체 화면에 공통으로 적용한다. 명세의 화면 시안도 이 규칙을 따른다. 명세 작업에서 새 공통 규칙이 정해지면 이 섹션에 더한다.

**기본**

- Material 3 기반. 색은 `AppTheme`의 색 역할(`primary`, `primaryContainer` 등)을 쓰고, 화면에서 색 값을 직접 정하지 않는다.
- 터치 영역은 최소 48dp, 모바일 세로 화면 기준으로 레이아웃한다. 웹에서도 좁은 폭(약 400px)에서 확인한다.
- 키보드가 올라와도 입력칸과 주요 버튼이 가려지지 않게 한다.
- **누를 때의 물결(ripple)·음영 효과는 쓰지 않는다.** `AppTheme`에서 `splashFactory`와 splash/highlight/hover 색을 끄고, 버튼류는 각 테마의 `overlayColor`를 투명으로 둔다. 새 버튼을 만들 때 따로 지정할 필요는 없다.

**선택 상태**

- 선택된 칩·버튼·토글은 `primaryContainer`로 채우고 테두리를 두지 않는다. 고르지 않은 상태는 테두리만 둔다.
- 선택 표시에 체크 아이콘이나 라디오 버튼을 쓰지 않는다. 채움 색으로만 구분한다.
- 평가 아이콘은 선택 여부와 상관없이 `evaluationColor` 색을 그대로 쓴다.
- 하나만 고르는 드롭다운의 메뉴 항목에는 값만 쓴다(예: `#포핸드`). 라디오 표시나 "하나만" 같은 설명을 붙이지 않는다.

**색**

- 차분한 톤을 쓴다. 차트 막대처럼 면적이 넓은 곳에 진한 색을 그대로 쓰지 않는다.
  - 지금의 통계 차트 막대 색은 평가 아이콘 색을 정리할 때 함께 바꾸기로 미뤘다.

**글과 표기**

- 칩·버튼·태그 나열에 `+` 같은 장식 기호를 붙이지 않는다. 태그는 `#태그`로 쓰고, 여러 개는 일정한 간격을 두고 나열한다.
- 누르는 즉시 적용되는 시트의 닫는 버튼은 `완료`가 아니라 `닫기`로 쓴다.
- 조작 안내는 짧은 문장으로 쓴다(예: 차트를 좌우로 밀어서 다른 세션을 볼 수 있어요). `6-12/12`처럼 숫자만으로 된 위치 표시는 쓰지 않는다.

**배치**

- 카드 안의 제목·컨트롤·범례가 한쪽으로 몰리지 않게 좌우 균형을 맞춘다.

## 데이터 모델 (drift)

enum 값은 drift의 텍스트 enum으로 저장한다. 스키마를 바꿀 때는 drift의 `schemaVersion`을 올리고 **마이그레이션을 작성해서 기존 데이터를 보존**한다.

**places (장소)**: 장소 하나 = 코트 하나. 시설 단위 그룹은 두지 않는다.

- id, name (유일), surface (hard / artificialGrass / clay / other), isIndoor (bool), createdAt, lastUsedAt
- 같은 시설의 실내/야외 코트는 "귀뚜라미 실내", "귀뚜라미 야외"처럼 별개 장소로 등록한다.

**sessions (일지 세션)**

- id
- sessionType: game / lesson / practice (기본값 game)
- date (날짜)
- startMinutes, endMinutes: 자정 기준 분(int, nullable). 예: 18:00 → 1080. 범위 06:00~24:00
- placeId (nullable)
- **surfaceSnapshot, isIndoorSnapshot, placeNameSnapshot**: 저장 시점의 장소 정보 복사본. 장소 정보가 나중에 수정돼도 과거 일지는 유지되고, **집계는 이 값으로 한다.**
- conditionScore: 1~3 (nullable, 1=별로 2=쏘쏘 3=굿)
- lastMealBucket: within1h / h1to2 / h2to3 / over3 (nullable). 세션 시작 기준 몇 시간 전
- cueId (nullable), cueApplied: yes / partial / no (nullable). 큐를 게임 중 의식적으로 적용했는지
- status: draft / complete (메모가 1개 이상이면 complete)
- tagReviewed (bool): 태그·평가 확인 단계 완료 여부. 저장 버튼에서 다시 추천을 돌린 메모(새로 쓰거나 고친 메모)가 있으면 false로 되돌린다(`AutoTagApplier`)
  - **불변식 (02에서 변경)**: tagReviewed = true인 세션은 모든 메모의 evaluationStatus가 confirmed이고(evaluation이 null인 메모가 없다), memoTags에 suggested 행이 없다. 2단계 완료 버튼이 남은 추천을 확정하고 null 평가를 none으로 채운 뒤에 true로 바꾼다. 조회·통계는 이 불변식에 기대어 확인 완료 일지의 값만 쓴다.
  - **status = draft인데 tagReviewed = true인 세션이 생길 수 있다.** 메인 목록의 태그 버튼은 작성 중 일지에도 나와서, 일지 저장 없이 2단계를 완료하면 이렇게 된다. 기획에 없던 상태이고 메인 페이지 작업 때 정리할 예정이다. 그때까지 확인 완료 일지만 다루는 조회·통계는 `status = complete`와 `tagReviewed = true`를 **함께** 건다(`SearchRepository`가 그렇게 한다).
- createdAt, updatedAt

**cues (큐)**

- id, text (유일. 정규화: 앞뒤 공백 제거, 연속 공백 하나로. 같은 텍스트는 재사용), createdAt, lastUsedAt
- Dart 쪽 getter 이름만 `cueText`다. drift의 `text()` 빌더와 이름이 겹쳐서 SQL 컬럼명(`text`)만 맞췄다.
- 사용 횟수와 최근 적용 결과는 sessions에서 계산한다.

**games (게임)**: 세션에 여러 개

- id, sessionId (세션 삭제 시 함께 삭제)
- format: womenDoubles(여복) / menDoubles(남복) / mixedDoubles(혼복) / openDoubles(잡복) / singles(단식)
- myScore, opponentScore (둘 다 nullable, 스코어 모름 허용), orderIndex

**memos (메모)**: 메모 한 줄 = 한 행. **조회·집계의 기본 단위.**

- id, sessionId (세션 삭제 시 함께 삭제), content, orderIndex, createdAt, updatedAt
- evaluation: good / bad / question / none (nullable)
  - **none = 평가 없음**("평가할 게 없다"고 정한 것), **null = 고르지 않음**(추천도 확정도 없음). 둘은 다르다. (02에서 변경)
  - 자동 추천은 키워드가 없으면 none, 잘함·못함 키워드가 함께 있으면 null(판단 보류)이다. 저장 시 confirmed 평가는 덮어쓰지 않지만, confirmed none만은 새 결과가 good/bad/question이면 suggested로 다시 추천한다.
- evaluationStatus: suggested / confirmed (nullable. evaluation이 null이면 null)
- lastTaggedContent: 자동 태그·평가 추천을 마지막으로 돌린 시점의 내용

**tagCategories (태그 분류)** (06에서 enum을 테이블로 옮김)

- id, name (유일), sortOrder (int, 작을수록 먼저), showInStats (bool, 기본값 false), createdAt
- showInStats = 통계에 보이기. 통계 탭의 차트 태그 드롭다운과 `태그 전체`일 때의 태그 칩 영역에 이 분류의 태그를 보여줄지 정한다.
- drift 행 클래스 이름은 `@DataClassName`으로 `TagCategoryRow`로 지정했다. 도메인 모델 `TagCategory`(`domain/models/`)와 겹치지 않게 하려는 것이다.

**tags (태그)**

- id, name (유일. 영문 대소문자만 다른 이름도 같은 이름으로 본다. DB 제약은 대소문자를 구분하므로 `TagRepository`가 검사한다)
- categoryId: tagCategories의 id를 가리키는 외래키. 필수 값이다. 분류 하나에 태그가 여러 개, 태그 하나는 분류 하나다. 연결은 tags 쪽에만 두고, 분류의 태그 수는 tags에서 센다.
- parentTagId (nullable. 예: 백발리의 부모는 발리. 부모 태그로 조회하면 자식도 포함). 부모 태그는 항상 categoryId가 같다. 위계는 2단계까지다.
- isArchived, createdAt
- 메모와 태그는 **이름이 아니라 id로 연결**한다.

**tagAliases (태그 인식 표현)**

- id, tagId, alias, confidence: sure / ambiguous
- (tagId, alias) 유일. 시드를 여러 번 돌려도 중복되지 않게 한다. alias 단독으로는 유일하지 않다(한 표현이 여러 태그에 걸릴 수 있다).
- drift 행 클래스 이름은 `@DataClassName`으로 `TagAliasRow`로 지정했다. 기본 규칙(끝의 `s` 제거)으로는 `TagAliase`가 되고, `TagAlias`는 도메인 모델과 겹친다.

**tagExclusions (제외 단어)**

- id, tagId, word. 해당 태그의 표현이 이 단어 안에 포함돼 있으면 태그를 붙이지 않는다. (tagId, word) 유일.

**memoTags (메모-태그 연결)**

- memoId, tagId (복합 기본키)
- source: auto / manual
- status: confirmed / suggested / rejected
- rejected는 사용자가 지운 자동 태그를 기억하는 상태. 다시 저장해도 같은 태그를 붙이지 않으며, 화면에는 표시하지 않는다.

### DB 저장 규칙

- **DateTime은 ISO-8601 텍스트로 저장한다** (`DriftDatabaseOptions(storeDateTimeAsText: true)`). `sessions.date`가 날짜 전용 값인데 유닉스 초로 저장하면 타임존에 따라 날짜가 하루 밀려 읽힐 수 있다. `sessions.date`는 로컬 자정으로 정규화해서 넣는다. **이 설정은 기존 데이터와 호환되지 않으므로 나중에 바꾸면 안 된다.**
- enum은 drift의 텍스트 enum이라 **DB에 각 값의 `name` 문자열이 그대로 들어간다.** 값 이름 변경·삭제는 마이그레이션에서 기존 행을 UPDATE해야 한다. 값 추가는 안전하다.
- **외래키 제약은 `beforeOpen`에서 `PRAGMA foreign_keys = ON`으로 켠다.** SQLite는 기본이 꺼짐이고 커넥션마다 켜야 한다. 안 켜면 아래 cascade가 전부 동작하지 않는다.
- **삭제 규칙**: 부모가 사라지면 자식이 의미를 잃는 "소유" 관계면 cascade, 부모와 자식이 독립적으로 존재하는 "참조" 관계면 걸지 않는다(=부모 삭제가 거부된다).
  - cascade: `games.sessionId`, `memos.sessionId`, `memoTags.memoId`, `memoTags.tagId`, `tagAliases.tagId`, `tagExclusions.tagId`
  - cascade 없음: `sessions.placeId`, `sessions.cueId`, `tags.parentTagId`, `tags.categoryId`(태그가 남은 분류는 DB에서도 지워지지 않는다). 태그를 지울 때는 자식의 parentTagId를 먼저 비운다(`TagRepository.remove`). 장소·큐 삭제는 아직 만들지 않았다. 장소 삭제를 만들 때는 `SET NULL`로 바꾼다 — 스냅샷이 있으니 placeId만 비워도 과거 일지 표시는 그대로다.
- **일지 삭제는 실행 취소를 받쳐야 하므로 지우기 전에 딸린 행을 전부 읽어 둔다** (`SessionRepository.remove` → `RemovedSession`). cascade로 사라진 games·memos·memoTags를 되돌리려면 그 행들이 필요하다. 복구는 세션을 먼저 넣고, 그다음 배치로 games → memos → memoTags 순으로 넣는다(외래키 순서).
- **CHECK 제약**: `sessions.startMinutes`/`endMinutes`는 360~1440, `conditionScore`는 1~3. 종료가 시작보다 이른 값은 **DB가 막지 않는다** — 자동 저장은 필수값 검사 없이 저장해야 하므로 검증은 화면에서 한다.

### 태그 사전 시드

- 기본 태그 사전(분류 6개 + 태그 58개 + 인식 표현 176개 + 제외 단어 7개)은 `lib/data/db/seed/tag_seed_data.dart`에 **순수 Dart 상수**로 두고, `tag_seeder.dart`가 `beforeOpen`에서 넣는다.
- `onCreate`가 아니라 `beforeOpen`인 이유: Android와 웹이 각각 별개 DB라 양쪽 첫 실행을 모두 덮어야 하고, 이미 테이블이 만들어진 개발 환경에도 시드가 들어가야 한다. `tagCategories`와 `tags`가 **모두** 비어 있을 때만 실제로 동작한다. 태그만 확인하면 태그를 모두 지운 사람에게 기본 태그가 되살아난다.
- **시드는 최초 1회만 돈다.** 이미 설치된 앱에 태그를 추가하려면 마이그레이션이 따로 필요하다.
- 명세(`docs/specs/01_journal_entry.md` 7번)를 고치면 `tag_seed_data.dart`도 함께 고친다. `test/data/db/tag_seeder_test.dart`가 카테고리별 개수와 confidence 표기를 검증한다.
- `AppDatabase`를 열면 항상 시드가 들어가므로, **테스트에서 tags는 비어 있지 않다.** 태그를 만드는 테스트는 시드와 겹치지 않는 이름을 쓴다.

### 웹(Chrome) DB

- `web/sqlite3.wasm`과 `web/drift_worker.js`를 저장소에 커밋해 두었다. **drift 버전을 올릴 때 이 두 파일도 같은 버전의 릴리스에서 다시 받아야 한다.** (`https://github.com/simolus3/drift/releases/download/drift-<버전>/`)
- **drift는 2.35.2 이상이어야 한다** (`pubspec.yaml`의 하한도 그렇게 올려 두었다). 2.35.0에는 웹 IndexedDB에서 **트랜잭션 안의 쓰기를 IndexedDB로 내보내지 않는** 버그가 있었다(drift #3864, 2.35.1에서 수정). 그다음 트랜잭션 밖의 쓰기가 일어날 때까지 메모리에만 남아서, 그 사이에 새로고침하거나 창을 닫으면 사라졌다. 실제로 겪은 증상:
  - 일지를 밀어서 지우고 새로고침하면 지운 일지가 되살아났다(삭제·복구가 트랜잭션이다).
  - 처음 열고 아무것도 입력하지 않은 채 새로고침하면, 테이블은 저장됐는데 시드와 `user_version`은 빠져서 열 때마다 `onCreate`가 다시 돌며 `index ... already exists`로 **영구히** 실패했다.
  - 메모 추가, 자동 태그, 저장 버튼도 트랜잭션이라 같은 위험이 있었다. 평소에는 바로 이어지는 자동 저장이 함께 내보내 줘서 드러나지 않았다.
  - Android(네이티브 SQLite)는 해당 없다.
- drift는 브라우저 기능에 따라 OPFS → IndexedDB 순으로 저장 방식을 고르고, 아무것도 못 쓰면 **에러 없이 `inMemory`로 떨어져 새로고침 시 데이터가 사라진다.** 어떤 방식이 선택됐는지 디버그 빌드에서 콘솔에 `[drift] 웹 저장 방식: ...`으로 남긴다.
- **`flutter run -d chrome`은 매번 임시 Chrome 프로필로 띄우고, 정상 종료될 때만 `.dart_tool/chrome-device/`로 복사한다.** 그래서 터미널에서 `q`로 끄거나 창을 닫으면 DB가 유지되지만, 프로세스를 강제 종료하면 그 실행 동안의 데이터가 유실된다.
- **개발용 웹 DB를 비우려면 `.dart_tool/chrome-device/`를 삭제한다.** 시드를 고친 뒤 새 태그 사전을 넣어보려면 이 방법을 쓴다(시드는 분류와 태그가 모두 빈 DB에서만 돌기 때문).
- **Android DB를 웹에서 보기**: Android에서 뽑은 DB 파일을 `web/dev_seed.sqlite`로 두고 `.dart_tool/chrome-device/`를 지운 뒤 실행한다. 디버그 빌드는 웹 DB가 없을 때만 이 파일로 시작한다(`lib/data/db/dev_seed/`). 예전 스키마여도 마이그레이션이 올려 준다. 개인 데이터라 `.gitignore`에 넣어 두었다.
- OPFS를 쓰려면 `Cross-Origin-Opener-Policy`/`Cross-Origin-Embedder-Policy` 헤더가 필요한데 `flutter run`에는 헤더 설정 옵션이 없다. 개발 중에는 shared worker + IndexedDB로 동작하며, 이것도 새로고침 후 유지된다.

## 라우트

| 경로                | 화면                       |
| ------------------- | -------------------------- |
| `/`                 | 메인 (일지 탭)             |
| `/search`           | 조회 (조회 탭)             |
| `/journal/new`      | 새 일지 작성 (1단계)       |
| `/journal/:id`      | 기존 일지 이어쓰기 (1단계) |
| `/journal/:id/tags` | 태그·평가 확인 (2단계)     |

- `/`와 `/search`는 `StatefulShellRoute.indexedStack`의 탭(하단 `NavigationBar`)이다. 탭을 바꿔도 각 탭의 상태(조회 필터, 스크롤 위치 등)가 유지되고, 앱을 다시 켜면 초기값이다. 탭 목록은 `lib/app/app_tabs.dart`의 `AppTab`에서 정의한다.
- `/journal/...`은 **셸 밖**의 전체 화면 라우트라 내비게이션 바가 보이지 않는다.
- Android 뒤로가기: 조회 탭에서는 일지 탭으로, 일지 탭에서는 앱 종료.

## 구현 현황

| 명세                                                                     | 상태                                                |
| ------------------------------------------------------------------------ | --------------------------------------------------- |
| `docs/specs/01_journal_entry.md` 일지 작성 MVP                           | 완료 (1~7단계, 웹 전체 흐름 점검)                   |
| `docs/specs/02_tag_review_completion.md` 태그 확인 완료 개선 (평가 없음) | 완료 (1~5단계, 웹 점검·v1 데이터 마이그레이션 확인) |
| `docs/specs/03_memo_search_stats.md` 메모 조회                           | 완료 (1~6단계, 실기기 데이터로 웹 점검. 태그 통계 탭은 준비 중 안내만) |
| `docs/specs/04_stats_session_trend.md` 태그 통계 탭: 세션별 평가 추이     | 완료 (1~5단계, 실기기 데이터로 웹 점검)             |
| `docs/specs/05_filter_restructure.md` 조회 필터 재구성                    | 완료 (1~3단계, 실기기 데이터로 웹 점검)             |

## 향후 계획 (지금 구현하지 않음, 구조는 확장 가능하게)

- 태그 통계 탭 보완: 지금 통계 탭을 쓰면서 기록의 추이에서 더 보고 싶은 것이 정리되면, 그때 통계 요소를 더할지 정한다(더하지 않을 수도 있다)
- 태그 관리 페이지 (이름 변경, 삭제, 동의어 편집)
- 레슨/볼머신 연습 세션 기록
- 사용자 수정으로부터 태그 사전 학습
