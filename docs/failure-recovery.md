# 권한 거부 3종 재현과 복구

세 시도 모두 일반 계정 `seunga`로, `/srv/practice` 안에서만 했습니다.

| 종류 | 오류 메시지 원문 | 확인한 원인 | 복구 명령어 | 복구 후 결과 |
|---|---|---|---|---|
| 읽기 거부 | `cat: read.txt: Permission denied` | 파일이 `----------`(000)라서 소유자에게 r이 없음 | `chmod 644 read.txt` | `secret` 읽힘 |
| 실행 거부 | `bash: line 1: ./run.sh: Permission denied` (종료 코드 126) | 파일이 `-rw-r--r--`라서 x가 없음 | `chmod u+x run.sh` | `seunga` 출력, 종료 코드 0 |
| 디렉토리 진입 거부 | `bash: line 1: cd: room: Permission denied` | 디렉토리가 `drw-r-xr-x`라서 소유자에게 x가 없음 | `chmod u+x room` | `in` 읽힘 |

## 1. 읽기 거부

```
$ echo secret > read.txt
$ chmod 000 read.txt
$ cat read.txt
cat: read.txt: Permission denied
$ ls -l read.txt
---------- 1 seunga seunga 7 Jan  1 06:28 read.txt
$ chmod 644 read.txt
$ cat read.txt
secret
```

## 2. 실행 거부

`echo $?`는 바로 앞 명령의 종료 코드입니다. 0은 성공, 126은 실행할 수 없다는 뜻입니다.

```
$ printf '#!/bin/bash\nwhoami\n' > run.sh
$ chmod u+x run.sh
$ ./run.sh; echo $?
seunga
0
$ chmod u-x run.sh
$ ./run.sh; echo $?
bash: line 1: ./run.sh: Permission denied
126
$ ls -l run.sh
-rw-r--r-- 1 seunga seunga 19 Jan  1 06:28 run.sh
$ chmod u+x run.sh
$ ./run.sh; echo $?
seunga
0
```

## 3. 디렉토리 진입 거부

```
$ mkdir room
$ echo in > room/in.txt
$ chmod u-x room
$ cd room
bash: line 1: cd: room: Permission denied
$ cat room/in.txt
cat: room/in.txt: Permission denied
$ ls -ld room
drw-r-xr-x 2 seunga seunga 4096 Jan  1 06:28 room
$ namei -l /srv/practice/room/in.txt
f: /srv/practice/room/in.txt
drwxr-xr-x root   root   /
drwxr-xr-x root   root   srv
drwxr-xr-x seunga root   practice
drw-r-xr-x seunga seunga room
                         in.txt - Permission denied
$ chmod u+x room
$ cat room/in.txt
in
$ ls -l room/in.txt
-rw-r--r-- 1 seunga seunga 3 Jan  1 06:28 room/in.txt
```

## 같은 Permission denied, 원인 구분하기

`cat read.txt`와 `cat room/in.txt`는 둘 다 `Permission denied`로 끝나지만 원인이 다릅니다.

1. `whoami`로 지금 어떤 계정인지 봅니다.
2. `ls -l 파일`로 파일 권한을 봅니다. `read.txt`는 여기서 r이 없는 것이 보였습니다.
3. `ls -ld 폴더`로 폴더 권한을 봅니다. `room`은 여기서 소유자 자리에 x가 없는 것이 보였습니다.
4. `namei -l 전체경로`로 길목마다 권한을 봅니다. `room` 다음의 `in.txt`에서 막힌 것이 보였습니다.

권한은 소유자, 그룹, 기타 중 처음 맞는 한 자리만 봅니다. `room`은 기타 자리에 x가 있었지만, seunga는 소유자라서 소유자 자리만 적용되어 거부됐습니다. 복구한 뒤 `in.txt`의 권한은 `-rw-r--r--`로, 파일에는 처음부터 문제가 없었습니다.
