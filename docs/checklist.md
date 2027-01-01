# 계정과 권한 점검 체크리스트

Ubuntu 22.04 컨테이너(linux-lab)에서 일반 계정 `seunga`로 실행한 결과입니다. 전체 기록은 [output.txt](output.txt)에 있습니다.

## 점검표

| 항목 | 확인 명령어 | 결과 |
|---|---|---|
| devuser가 devteam 소속인가 | `id devuser` | `groups=1002(devuser),1001(devteam)` 소속 맞음 |
| guestuser는 devteam 밖인가 | `id guestuser` | `groups=1003(guestuser)` devteam 없음 |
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

**결과가 달랐던 이유:** (내 말로 쓸 칸 1)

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

**세 자리 중 거부를 만든 자리와 이유:** (내 말로 쓸 칸 2)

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

**실행 계정을 확인해야 하는 이유와 sudo를 써야 하는 범위:** (내 말로 쓸 칸 3)
