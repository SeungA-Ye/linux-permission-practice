# 아무나 내 문서를 삭제하지 못하게 하기

> **한마디로:** 리눅스에 회원 두 명과 팀 하나를 만들고, 권한을 바꿔 가며 **누가 되고 누가 막히는지** 직접 확인했습니다.

위에서 아래로 읽으면 그대로 설명 순서가 됩니다. (약 3분)

## 먼저 알아둘 말

| 말 | 쉬운 뜻 |
|---|---|
| 리눅스 | 서버에서 많이 쓰는 운영체제 |
| 사용자(계정) | 컴퓨터를 쓰는 회원 한 명 |
| 그룹 | 회원을 묶은 팀 |
| 디렉토리 | 폴더 |
| 권한 | 누가 무엇을 할 수 있는지 정한 표시 |
| root / sudo | 관리자 계정 / 관리자 힘을 잠깐 빌리는 명령 |
| 프로세스 | 지금 실행 중인 프로그램 |

## 1. 무엇을 만들었나

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 400}}}%%
flowchart TB
    subgraph lab["연습용 컴퓨터 (Ubuntu 22.04)"]
        subgraph team["devteam 그룹"]
            dev["👩‍💻 devuser"]
        end
        me["🙋 seunga (나)"]
        guest["🚶 guestuser"]
        subgraph p["📁 /srv/practice"]
            shared["🔒 shared<br/>devteam만 쓰는 폴더"]
        end
    end
    me -->|"✅ 읽기, 만들기"| p
    dev -->|"✅ 읽기, 쓰기"| shared
    guest -->|"❌ 거부"| shared
```

- **설명:** 저는 회원 두 명을 만들고 한 명만 팀에 넣었습니다. 그리고 팀만 쓰는 폴더를 만들었습니다.
- **보여 줄 곳:** [사용자와 그룹 확인](docs/checklist.md#1-사용자와-그룹)

## 2. 권한은 어떻게 읽나

`drwxrws---`(숫자로 2770)는 네 덩어리로 끊어 읽습니다.

| `d` | `rwx` | `rws` | `---` |
|:---:|:---:|:---:|:---:|
| 종류 | 소유자 | 그룹 | 기타 |
| 폴더 | 7 = 모두 가능 | 7 = 모두 가능 | 0 = 모두 불가 |

맨 앞의 2(`s`)는 이 폴더에 새로 생기는 파일도 같은 그룹 것으로 만드는 표시입니다.

| 글자 | 숫자 | 📄 파일에서는 | 📁 폴더에서는 |
|:---:|:---:|---|---|
| r | 4 | 내용 읽기 | 이름 목록 보기 |
| w | 2 | 내용 고치기 | 안에 파일 만들기, 지우기 |
| x | 1 | 실행하기 | 안으로 들어가기 |

- **설명:** 같은 글자라도 파일과 폴더에서 뜻이 다릅니다.
- **보여 줄 곳:** [rwx 대응표](docs/checklist.md#3-rwx-대응표)

## 3. 똑같은 읽기 전용 파일인데 왜 결과가 달랐나

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 400}}}%%
flowchart TB
    f["📄 readonly.txt<br/>권한 444 (읽기 전용)"]
    f --> a["첫 번째 시도<br/>📁 폴더 755, 쓰기 있음"]
    f --> b["두 번째 시도<br/>📁 폴더 555, 쓰기 없음"]
    a --> a2["✅ 삭제됨"]
    b --> b2["❌ Permission denied<br/>파일이 남아 있음"]
    style a2 fill:#d3f9d8,stroke:#2b8a3e,color:#000
    style b2 fill:#ffe3e3,stroke:#c92a2a,color:#000
```

- **설명:** 폴더는 안에 든 파일 이름을 적은 목록표와 같습니다. 삭제는 목록표에서 이름을 지우는 일이라, 파일이 아니라 폴더의 쓰기 권한이 정합니다.
- **보여 줄 곳:** [두 번의 삭제 기록](docs/checklist.md#2-읽기-전용-파일-삭제-실험)

## 4. 팀 폴더에 누가 들어갈 수 있나

| 계정 | 팀 소속 | 목록 보기 | 파일 만들기 | 들어가기 |
|---|:---:|:---:|:---:|:---:|
| devuser | 👥 devteam | ✅ | ✅ | ✅ |
| guestuser | 없음 | ❌ | ❌ | ❌ |
| seunga (나) | 없음 | ❌ | ❌ | ❌ |

- **설명:** 팀에 든 devuser만 들어갔습니다. 폴더를 만든 저도 팀이 아니라서 막혔습니다.
- **보여 줄 곳:** [공유 폴더 기록](docs/checklist.md#4-공유-디렉토리), [계정별 접근 범위 표](docs/bonus.md)

## 5. 같은 Permission denied, 원인은 어떻게 찾나

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 400}}}%%
flowchart TB
    s["❌ Permission denied"] --> w["whoami<br/>나는 누구?"]
    w --> l["ls -l 파일"]
    l --> q1{"파일에 필요한<br/>권한이 있나?"}
    q1 -->|"r 없음"| r["읽기 거부<br/>🔧 chmod 644 read.txt"]
    q1 -->|"x 없음"| x["실행 거부 (코드 126)<br/>🔧 chmod u+x run.sh"]
    q1 -->|"있음, 또는 안 보임"| d["ls -ld 폴더, namei -l 경로"]
    d -->|"폴더에 x 없음"| e["진입 거부<br/>🔧 chmod u+x room"]
```

- **설명:** 오류 문구는 같아도 원인은 셋이었습니다. 파일을 먼저 보고, 문제가 없으면 폴더를 봤습니다.
- **보여 줄 곳:** [거부 3종 재현과 복구](docs/failure-recovery.md)

## 6. 프로그램은 누구의 힘으로 움직이나

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 400}}}%%
flowchart LR
    me["🙋 seunga"] -->|"sleep 300"| p1["프로세스<br/>주인: seunga"]
    me -->|"sudo sleep 300"| p2["프로세스<br/>주인: root"]
    k["seunga가 그냥 kill"] -->|"❌ Operation not permitted"| p2
    sk["sudo kill"] -->|"✅ 종료"| p2
```

- **설명:** 같은 명령이라도 sudo를 붙이면 주인이 root가 됩니다. 그래서 일반 계정으로는 끌 수 없었습니다.
- **보여 줄 곳:** [실행 계정 기록](docs/checklist.md#5-프로세스-실행-계정)

## 7. 왜 사람마다 말고 그룹에 권한을 주나

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 400}}}%%
flowchart LR
    a["👩‍💻 devuser"] --> g["👥 devteam 그룹"]
    n1["➕ 새 팀원 1"] -.->|"그룹에 넣기만"| g
    n2["➕ 새 팀원 2"] -.->|"그룹에 넣기만"| g
    g -->|"권한은 한 번만 설정"| s["🔒 shared 폴더 (2770)"]
```

- **설명:** 팀원이 늘어도 폴더 권한은 그대로 두고 그룹에 넣기만 하면 됩니다. 나간 사람은 그룹에서 빼면 됩니다.
- **보여 줄 곳:** [그룹으로 권한을 주는 이유](docs/checklist.md#7-그룹으로-권한을-주는-이유)

## 8. 권한을 좁히면 무엇이 좋고 불편한가

| 👍 보안이 좋아진 점 | 👎 불편해진 점 |
|---|---|
| guestuser가 팀 메모를 읽지도, 파일을 만들지도 못했습니다. | 폴더를 만든 저도 팀이 아니라서 못 들어갔습니다. 그룹에 추가되고 다시 로그인해야 합니다. |

- **설명:** 불편하다고 모두에게 열지(777) 않고, 필요한 사람만 그룹에 넣습니다.
- **보여 줄 곳:** [좋은 점과 불편한 점](docs/checklist.md#8-권한을-좁혔을-때-좋은-점과-불편한-점), [명령어를 고른 이유와 다른 방법](docs/checklist.md#6-명령어를-고른-이유와-다른-방법)

## 9. 막혔던 점

- **sudo가 암호를 묻지 못함:** 실습을 시작하자 `sudo: a terminal is required to read the password` 오류가 났습니다. 컨테이너에 들어가는 명령을 `docker exec -it -u seunga` 방식으로 바꿔 해결했습니다.

## 예상 질문

질문을 누르면 답이 열립니다.

<details>
<summary>room 폴더는 기타 자리에 x가 있었는데 왜 막혔나요?</summary>

권한은 소유자, 그룹, 기타 중 처음 맞는 한 자리만 봅니다. 저는 소유자라서 x가 없는 소유자 자리만 적용됐습니다.

</details>

<details>
<summary>왜 처음부터 root로 실습하지 않았나요?</summary>

root로는 읽기 거부와 폴더 진입 거부가 생기지 않아서, 막히는 상황을 확인할 수 없습니다.

</details>

<details>
<summary>종료 코드 126은 무슨 뜻인가요?</summary>

파일은 찾았지만 실행할 수 없다는 뜻입니다. 실행 권한을 돌려주자 성공을 뜻하는 0이 나왔습니다.

</details>

## 파일 안내

| 파일 | 내용 |
|---|---|
| [docs/checklist.md](docs/checklist.md) | 계정과 권한 점검 체크리스트 |
| [docs/failure-recovery.md](docs/failure-recovery.md) | 거부 3종의 재현, 원인, 복구 |
| [docs/bonus.md](docs/bonus.md) | 계정별 접근 범위 표 |
| [docs/output.txt](docs/output.txt) | 실습 전체 실행 기록 원문 |
| [docs/group-check.txt](docs/group-check.txt) | devteam 구성원 조회 기록 |
| [lab.sh](lab.sh) | 단계마다 멈추며 실습을 진행하는 스크립트 |

## AI에 맡긴 것 / 직접 판단한 것 / 검증 방법

- AI에 맡긴 것: 연습 환경 준비, `lab.sh` 작성과 사전 동작 확인, 실행 결과를 문서로 정리, README의 구성과 그림, 설명 문장, 예상 질문의 답, 체크리스트의 이유 설명 3개(삭제 결과가 다른 이유, 거부를 만든 자리, sudo 범위)의 초안, AI 사전평가에서 부족하다고 나온 설명(명령어를 고른 이유, 그룹의 장점, 보안과 불편)의 초안
- 직접 판단한 것: 집 PC 설치, AWS, 깃허브 코드스페이스 중 설치가 필요 없는 코드스페이스를 골랐습니다.
- 검증 방법: `lab.sh`를 내 연습 환경에서 직접 실행했고, 문서의 출력은 그 기록([output.txt](docs/output.txt))에서 옮겼습니다. 그룹 조회([group-check.txt](docs/group-check.txt))만 AI가 같은 환경에서 실행했습니다.
