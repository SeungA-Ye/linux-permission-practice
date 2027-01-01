# 계정별 접근 범위

목록 읽기는 `ls`, 파일 만들기는 `touch`, 진입은 `cd`로 확인했습니다. 칸은 "됨" 또는 거부 메시지 원문입니다.

| 계정 | 디렉토리 | 목록 읽기 | 파일 만들기 | 진입 |
|---|---|---|---|---|
| seunga | /srv/practice | 됨 | 됨 | 됨 |
| seunga | /srv/practice/shared | `ls: cannot open directory '/srv/practice/shared': Permission denied` | `touch: cannot touch '/srv/practice/shared/test_seunga': Permission denied` | `bash: line 1: cd: /srv/practice/shared: Permission denied` |
| devuser | /srv/practice | 됨 | `touch: cannot touch '/srv/practice/test_devuser': Permission denied` | 됨 |
| devuser | /srv/practice/shared | 됨 | 됨 | 됨 |
| guestuser | /srv/practice | 됨 | `touch: cannot touch '/srv/practice/test_guestuser': Permission denied` | 됨 |
| guestuser | /srv/practice/shared | `ls: cannot open directory '/srv/practice/shared': Permission denied` | `touch: cannot touch '/srv/practice/shared/test_guestuser': Permission denied` | `-bash: line 1: cd: /srv/practice/shared: Permission denied` |

공유 디렉토리의 소유자는 root이고 그룹은 devteam(2770)입니다. 그래서 devteam이 아닌 seunga도 guestuser와 똑같이 거부됩니다.
