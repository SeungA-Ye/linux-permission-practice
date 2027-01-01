# 계정과 권한 점검 체크리스트

Ubuntu 22.04 컨테이너(linux-lab)에서 일반 계정 `seunga`로 실행한 결과입니다. 전체 기록은 [output.txt](output.txt)에 있습니다.

## 점검표

| 항목 | 확인 명령어 | 결과 |
|---|---|---|
| devuser가 devteam 소속인가 | `id devuser` | `groups=1002(devuser),1001(devteam)` 소속 맞음 |
| guestuser는 devteam 밖인가 | `id guestuser` | `groups=1003(guestuser)` devteam 없음 |
| devteam에 누가 있는가 | `getent group devteam` | `devteam:x:1001:devuser` devuser 한 명 |
| 계정이 바뀌었는가 | `sudo su - devuser -c whoami` | `devuser` (guestuser도 `guestuser`로 확인) |
| 실습 폴더 권한 | `ls -ld /srv/practice` | `drwxr-xr-x` (755), 소유자 seunga |
| 공유 폴더 권한 (devuser로 전환 후) | `ls -ld /srv/practice/shared` | `drwxrws---` (2770), 소유자 root, 그룹 devteam |
| devuser 쓰기 | `echo hello > /srv/practice/shared/memo.txt` | 됨 |
| devuser 읽기 | `cat /srv/practice/shared/memo.txt` | 됨 (`hello`) |
| guestuser 읽기 | `cat /srv/practice/shared/memo.txt` | `Permission denied` |
| guestuser 쓰기 | `touch /srv/practice/shared/memo2.txt` | `Permission denied`, 파일도 생기지 않음 |
| 프로세스 실행 계정 | `ps -eo user:20,pid,comm \| grep sleep` | 하나는 seunga, 하나는 root |

## 1. 사용자와 그룹

```
$ sudo groupadd devteam
$ sudo useradd -m -s /bin/bash devuser
$ sudo useradd -m -s /bin/bash guestuser
$ sudo usermod -aG devteam devuser
$ id devuser
uid=1001(devuser) gid=1002(devuser) groups=1002(devuser),1001(devteam)
$ id guestuser
uid=1002(guestuser) gid=1003(guestuser) groups=1003(guestuser)
$ whoami
seunga
$ sudo su - devuser -c whoami
devuser
$ sudo su - guestuser -c whoami
guestuser
```

그룹 쪽에서도 다시 확인한 출력입니다. ([group-check.txt](group-check.txt))

```
$ getent group devteam
devteam:x:1001:devuser
$ id -nG devuser
devuser devteam
$ id -nG guestuser
guestuser
```

`devteam:x:1001:devuser`는 그룹 이름, 암호 자리, 그룹 번호, 구성원 순서입니다. 구성원이 devuser 한 명이고 guestuser는 없습니다.

## 2. 읽기 전용 파일 삭제 실험

| 시도 | 결과 |
|---|---|
| 실습 디렉토리에 읽기 전용 파일을 만들고 삭제 | 삭제됨. 파일이 남아 있지 않음 |
| 같은 파일을 다시 만들고, 디렉토리의 쓰기 권한을 제거한 뒤 삭제 | 삭제 안 됨. `rm: cannot remove 'readonly.txt': Permission denied` |

첫 번째 시도:

```
$ echo hi > readonly.txt
$ chmod 444 readonly.txt
$ ls -l readonly.txt
-r--r--r-- 1 seunga seunga 3 Jan  1 06:28 readonly.txt
$ ls -ld /srv/practice
drwxr-xr-x 2 seunga root 4096 Jan  1 06:28 /srv/practice
$ rm -f readonly.txt
$ ls -l readonly.txt
ls: cannot access 'readonly.txt': No such file or directory
```

두 번째 시도:

```
$ echo hi > readonly.txt
$ chmod 444 readonly.txt
$ chmod u-w /srv/practice
$ ls -ld /srv/practice
dr-xr-xr-x 2 seunga root 4096 Jan  1 06:28 /srv/practice
$ rm -f readonly.txt
rm: cannot remove 'readonly.txt': Permission denied
$ ls -l readonly.txt
-r--r--r-- 1 seunga seunga 3 Jan  1 06:28 readonly.txt
$ chmod u+w /srv/practice
$ ls -ld /srv/practice
drwxr-xr-x 2 seunga root 4096 Jan  1 06:28 /srv/practice
```

**결과가 달랐던 이유:** 파일을 지울 수 있는지는 파일 자체의 권한이 아니라 그 파일이 들어 있는 디렉토리의 쓰기 권한이 정합니다. 디렉토리는 안에 든 파일 이름을 적어 둔 목록표와 같고, 삭제는 파일 내용을 고치는 일이 아니라 목록표에서 이름을 지우는 일이기 때문입니다. 파일 권한은 두 번 모두 444로 같았습니다. 첫 번째는 디렉토리에 쓰기 권한이 있어서(755) 지워졌고, 두 번째는 쓰기 권한을 빼서(555) 거부됐습니다.

## 3. rwx 대응표

| 대상 | r로 할 수 있던 것 | w로 할 수 있던 것 | x로 할 수 있던 것 | 숫자 표기 |
|---|---|---|---|---|
| 파일 | 내용 읽기 (`cat`) | 내용 쓰기 (`echo >`) | 프로그램으로 실행 (`./run.sh`) | 444 = 모두 r만 켬 |
| 디렉토리 | 안의 이름 목록 보기 (`ls`) | 안에 파일 만들기, 지우기 (`touch`, `rm`) | 안으로 들어가기 (`cd`) | 555 = r과 x만 켬, w는 끔 |

## 4. 공유 디렉토리

devuser(그룹 안) 성공:

```
$ mkdir shared
$ sudo chown root:devteam shared
$ sudo chmod 2770 shared
$ sudo su - devuser -c "ls -ld /srv/practice/shared"
drwxrws--- 2 root devteam 4096 Jan  1 06:28 /srv/practice/shared
$ sudo su - devuser -c "echo hello > /srv/practice/shared/memo.txt"
$ sudo su - devuser -c "cat /srv/practice/shared/memo.txt"
hello
```

guestuser(그룹 밖) 거부:

```
$ sudo su - guestuser -c "cat /srv/practice/shared/memo.txt"
cat: /srv/practice/shared/memo.txt: Permission denied
$ sudo su - guestuser -c "touch /srv/practice/shared/memo2.txt"
touch: cannot touch '/srv/practice/shared/memo2.txt': Permission denied
```

거부된 뒤 memo2.txt가 생기지 않았는지 devuser로 확인:

```
$ sudo su - devuser -c "ls -l /srv/practice/shared"
total 4
-rw-rw-r-- 1 devuser devteam 6 Jan  1 06:28 memo.txt
```

**세 자리 중 거부를 만든 자리와 이유:** 2770의 마지막 자리인 기타(0)가 거부를 만들었습니다. guestuser는 소유자(root)도 아니고 devteam 그룹도 아니라서 기타에 해당하고, 그 자리에는 r, w, x가 하나도 없습니다. devuser는 devteam이라서 그룹 자리(7)가 적용되어 읽고 쓸 수 있었습니다.

**한 줄 요약:** 숫자 2770 중 기타 자리가 0이라서, 팀 밖 사람은 보기, 쓰기, 들어가기를 모두 할 수 없습니다.

## 5. 프로세스 실행 계정

```
$ sleep 300 &
$ sudo sleep 300 &
$ ps -eo user:20,pid,comm | grep sleep
seunga                   443 sleep
root                     447 sleep
$ kill $(pgrep -u root -x sleep)
bash: line 1: kill: (447) - Operation not permitted
$ sudo kill $(pgrep -u root -x sleep)
$ kill 443
```

- 그냥 실행한 `sleep`은 seunga, `sudo`로 실행한 `sleep`은 root가 실행 계정으로 나왔습니다.
- 일반 계정으로 root의 `sleep`을 kill하자 `Operation not permitted`로 거부됐고, `sudo kill`로는 종료됐습니다.

**실행 계정을 확인해야 하는 이유와 sudo를 써야 하는 범위:** 프로세스는 실행한 계정의 권한으로 움직입니다. 그래서 실행 계정을 봐야 그 프로그램이 어떤 파일을 읽고 고칠 수 있는지 알 수 있습니다. root로 실행한 프로그램은 실수하거나 공격당했을 때 피해가 컴퓨터 전체로 번질 수 있습니다. 그래서 sudo는 계정 만들기, 소유자 바꾸기처럼 관리자 권한이 꼭 필요한 명령에만 쓰고, 나머지는 일반 계정으로 실행합니다.

| sudo를 쓴 경우 (관리자 일) | sudo를 쓰지 않은 경우 (내 일) |
|---|---|
| `/srv/practice` 만들기, 계정과 그룹 만들기 | 내 폴더 안에서 파일 만들기, 지우기 |
| 공유 디렉토리의 소유자와 권한 바꾸기 | 내 파일의 권한 바꾸기 (`chmod`) |
| 다른 계정으로 전환하기, root의 프로세스 끄기 | 셸 파일 실행하기 (`./run.sh`) |

위험 예: root로 실행한 프로그램이 지울 경로를 잘못 읽으면, 폴더의 쓰기 권한이 없어도 삭제가 됩니다. 이번 실습의 `rm` 거부 같은 안전장치가 동작하지 않습니다. 그래서 `ps -eo user:20,pid,comm`으로 root로 도는 프로그램이 있는지 먼저 봅니다.

## 6. 명령어를 고른 이유와 다른 방법

| 한 일 | 고른 명령어 | 고른 이유 | 다른 방법과 차이 |
|---|---|---|---|
| 그룹에 넣기 | `usermod -aG devteam devuser` | `-a`가 있어 기존 그룹을 지우지 않고 더함 | `gpasswd -a devuser devteam`도 같은 결과. `-a` 없이 `-G`만 쓰면 다른 추가 그룹에서 빠짐 |
| 소속 확인 | `id devuser` | 번호와 모든 그룹을 한 줄로 보여 줌 | `groups devuser`는 이름만 보임. `getent group devteam`은 그룹 쪽에서 구성원을 봄 |
| 계정 전환 | `sudo su - devuser` | `-`가 그 계정으로 새로 로그인한 것과 같은 환경을 만듦 | `sudo -u devuser 명령`은 명령 하나만 그 계정으로 실행 |
| 폴더 쓰기 권한 빼기 | `chmod u-w` | 바꿀 권한 하나만 바뀌어 비교가 분명함 | `chmod 555`는 세 자리를 모두 새로 정함 |
| 공유 폴더 권한 | `chmod 2770` | 소유자, 그룹, 기타를 한 번에 정확히 정함 | `chmod u=rwx,g=rwxs,o=`도 같은 뜻 |
| 삭제 | `rm -f` | 확인 물음 없이 권한 결과만 볼 수 있음 | `rm`은 읽기 전용 파일이면 지울지 먼저 물음 |
| 폴더 권한 보기 | `ls -ld` | 폴더 자체의 권한을 보여 줌 | `ls -l`은 폴더 안의 목록을 보여 줌 |
| 길목 권한 보기 | `namei -l` | 경로의 폴더를 하나씩 모두 보여 줌 | `ls -ld`를 폴더마다 반복해도 됨 |
| 실행 계정 확인 | `ps -eo user:20,pid,comm` | 필요한 세 칸만 보이고 계정 이름이 잘리지 않음 | `ps aux`는 정보가 많고 긴 계정 이름은 줄여서 보임 |

## 7. 그룹으로 권한을 주는 이유

- **관리가 쉽습니다.** 권한을 사람마다 정하지 않고 폴더에 그룹 권한 하나만 정합니다. 누가 쓸 수 있는지는 `getent group devteam` 한 줄로 확인합니다.
- **계정이 늘어도 폴더 권한은 그대로입니다.** 새 팀원이 10명 와도 그룹에 넣기만 하면 되고(`usermod -aG devteam 새계정`), 나간 사람은 그룹에서 빼면 됩니다(`gpasswd -d 계정 devteam`). 바뀐 소속은 다시 로그인하면 적용됩니다.
- **그룹이 없다면** 소유자 한 명만 쓰게 하거나, 기타 자리를 열어 모두에게 허용해야 합니다. 둘 다 "우리 팀만"을 표현하지 못합니다.

## 8. 권한을 좁혔을 때 좋은 점과 불편한 점

| 구분 | 이번 실습의 사례 |
|---|---|
| 보안이 좋아진 점 | guestuser가 `memo.txt`를 읽지도, `memo2.txt`를 만들지도 못했습니다. 팀 밖 사람이 자료를 보거나 망가뜨릴 수 없습니다. |
| 불편해진 점 | 폴더를 만든 seunga도 devteam이 아니라서 `shared`에 들어가지 못했습니다. 필요하면 관리자에게 그룹 추가를 부탁하고 다시 로그인해야 합니다. |

그래서 막힌 사람이 생기면 권한을 777로 모두 여는 대신, 꼭 필요한 사람만 그룹에 넣습니다.
