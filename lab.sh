#!/bin/bash
# 미션 4-1 실습 진행 도우미. 일반 계정(seunga)으로 실행합니다.
# 단계마다 멈추므로 먼저 결과를 예상해 보고 Enter를 누르세요.
# 화면에 나온 명령과 출력은 ~/output.txt 에도 저장됩니다.
umask 022
P=/srv/practice
if [ "$(id -u)" = 0 ]; then echo "root가 아니라 일반 계정으로 실행하세요."; exit 1; fi
sudo -v || exit 1
if [ -e $P ] || id devuser >/dev/null 2>&1; then
  read -rp "이전 실습($P, devuser, guestuser, devteam)을 지우고 처음부터 할까요? (y 입력) " a
  [ "$a" = y ] || exit 1
  sudo rm -rf $P
  sudo userdel -r devuser 2>/dev/null; sudo userdel -r guestuser 2>/dev/null
  sudo groupdel devteam 2>/dev/null
fi
cd ~ || exit 1
exec > >(tee ~/output.txt) 2>&1
say(){ echo; echo "### $*"; }
stop(){ sleep 0.3; [ -n "$NOPAUSE" ] || read -rp "(예상해 보고 Enter) " _ </dev/tty 2>/dev/tty; }
r(){ echo "\$ $*"; bash -c "$*"; }

say "준비: 실습 폴더"; stop
r 'sudo mkdir /srv/practice'
r 'sudo chown $(whoami) /srv/practice'
r 'ls -ld /srv/practice'
cd $P || exit 1

say "요구사항 1: 사용자 2명과 그룹 1개"; stop
r 'sudo groupadd devteam'
r 'sudo useradd -m -s /bin/bash devuser'
r 'sudo useradd -m -s /bin/bash guestuser'
r 'sudo usermod -aG devteam devuser'
r 'id devuser'
r 'id guestuser'
r 'whoami'
r 'sudo su - devuser -c whoami'
r 'sudo su - guestuser -c whoami'

say "요구사항 2, 첫 번째 시도: 읽기 전용 파일은 지워질까?"; stop
r 'echo hi > readonly.txt'
r 'chmod 444 readonly.txt'
r 'ls -l readonly.txt'
r 'ls -ld /srv/practice'
r 'rm -f readonly.txt'
r 'ls -l readonly.txt'

say "요구사항 2, 두 번째 시도: 폴더의 쓰기 권한을 빼면?"; stop
r 'echo hi > readonly.txt'
r 'chmod 444 readonly.txt'
r 'chmod u-w /srv/practice'
r 'ls -ld /srv/practice'
r 'rm -f readonly.txt'
r 'ls -l readonly.txt'
r 'chmod u+w /srv/practice'
r 'ls -ld /srv/practice'

say "요구사항 3: devteam만 쓰는 폴더. devuser와 guestuser는 각각 어떻게 될까?"; stop
r 'mkdir shared'
r 'sudo chown root:devteam shared'
r 'sudo chmod 2770 shared'
r 'sudo su - devuser -c "ls -ld /srv/practice/shared"'
r 'sudo su - devuser -c "echo hello > /srv/practice/shared/memo.txt"'
r 'sudo su - devuser -c "cat /srv/practice/shared/memo.txt"'
r 'sudo su - guestuser -c "cat /srv/practice/shared/memo.txt"'
r 'sudo su - guestuser -c "touch /srv/practice/shared/memo2.txt"'
r 'sudo su - devuser -c "ls -l /srv/practice/shared"'

say "요구사항 4-1: 읽기 거부와 복구"; stop
r 'echo secret > read.txt'
r 'chmod 000 read.txt'
r 'cat read.txt'
r 'ls -l read.txt'
r 'chmod 644 read.txt'
r 'cat read.txt'

say "요구사항 4-2: 실행 거부와 복구"; stop
r "printf '#!/bin/bash\nwhoami\n' > run.sh"
r 'chmod u+x run.sh'
r './run.sh; echo $?'
r 'chmod u-x run.sh'
r './run.sh; echo $?'
r 'ls -l run.sh'
r 'chmod u+x run.sh'
r './run.sh; echo $?'

say "요구사항 4-3: 폴더 진입 거부와 복구"; stop
r 'mkdir room'
r 'echo in > room/in.txt'
r 'chmod u-x room'
r 'cd room'
r 'cat room/in.txt'
r 'ls -ld room'
r 'namei -l /srv/practice/room/in.txt'
r 'chmod u+x room'
r 'cat room/in.txt'
r 'ls -l room/in.txt'

say "요구사항 5: 누가 실행한 프로세스인가? 남의 것을 끌 수 있을까?"; stop
echo '$ sleep 300 &'; sleep 300 & MINE=$!
echo '$ sudo sleep 300 &'; sudo sleep 300 & RS=$!; sleep 1
r 'ps -eo user:20,pid,comm | grep sleep'
r 'kill $(pgrep -u root -x sleep)'
r 'sudo kill $(pgrep -u root -x sleep)'
r "kill $MINE"
wait $MINE $RS 2>/dev/null

say "보너스: 계정별 접근 범위"; stop
for u in "$(whoami)" devuser guestuser; do for d in $P $P/shared; do
  echo "--- $u, $d"
  for c in "ls $d" "touch $d/test_$u" "cd $d"; do
    echo "\$ $c"
    if [ "$u" = "$(whoami)" ]; then bash -c "$c" && echo "(됨)"; else sudo su - $u -c "$c" && echo "(됨)"; fi
  done
done; done
sudo rm -f $P/test_* ; sudo bash -c "rm -f $P/shared/test_*"
say "끝. 기록은 ~/output.txt 에 있습니다."
sleep 0.5
