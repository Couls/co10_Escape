#!/bin/zsh
# Runs the automatic scenario in the real game on a Mac and prints what happened.
#   Tests/run.sh [vanilla|rhs] [all|fight|host] [extra Arma arguments, e.g. -mod=...]
# The Mac port writes no .rpt, so results travel through the player profile.
# Your profile and graphics settings are copied first and put back afterwards.
set -u
ROOT=${0:A:h:h}; BUILD=${1:-vanilla}; PHASE=${2:-all}; (( $# > 2 )) && shift 2 || set --
GAME=~/"Library/Application Support/Steam/steamapps/common/Arma 3"
DATA=~/"Library/Application Support/com.vpltd.Arma3/GameDocuments/Arma 3"
pgrep -f 'ArmA3.*/MacOS/' >/dev/null && { echo "Arma 3 is already running. Close it first."; exit 2; }
KEEP=$(mktemp -d); cp -p "$DATA"/Arma3.cfg "$DATA"/*.Arma3Profile $KEEP/
PID=
finish() {
	trap - EXIT INT TERM
	if [[ -n $PID ]]; then kill -TERM $PID 2>/dev/null; for i in {1..20}; do kill -0 $PID 2>/dev/null || break; sleep 0.5; done; kill -KILL $PID 2>/dev/null; fi
	cp -p $KEEP/* "$DATA"/ && rm -rf $KEEP
	rm -rf "$GAME/Missions/DuoTest.Altis" "$GAME/MPMissions/DuoTest.Altis" "$GAME/duotest.cfg"
}
trap finish EXIT; trap "finish; exit 130" INT TERM
cd $ROOT && ./build.py --only $BUILD --test $PHASE --dir >/dev/null || exit 1
WHERE=Missions; START=(-skipIntro -world=empty -autotest=duotest.cfg)
# Hosting: this Mac only, behind a random password. Arma cannot pick the mission by itself here,
# so somebody has to choose Escape Duo in the list, press Play, take a slot and press OK
[[ $PHASE == host ]] && { WHERE=MPMissions; START=(-host -config=duotest.cfg -skipIntro -world=empty); }
rm -rf "$GAME/$WHERE/DuoTest.Altis"; mv Build/*_Escape_Duo_*(/[1]) "$GAME/$WHERE/DuoTest.Altis"
print 'class TestMissions { class Duo { campaign = ""; mission = "missions\\DuoTest.Altis"; }; };' > "$GAME/duotest.cfg"
[[ $PHASE == host ]] && print "hostname = \"DuoTest\"; password = \"$(openssl rand -hex 12)\"; maxPlayers = 2; loopback = 1; upnp = 0; BattlEye = 0; verifySignatures = 0; persistent = 1; class Missions { class Duo { template = \"DuoTest.Altis\"; difficulty = \"Regular\"; }; };" > "$GAME/duotest.cfg"
cd "$GAME"; ./ArmA3.app/Contents/MacOS/ArmA3 -window -nosplash -noPause $START "$@" >/dev/null 2>&1 & PID=$!
VARS=(~/"Library/Application Support/com.vpltd.Arma3/GameDocuments/Arma 3"/*.vars.Arma3Profile(N[1]))
for i in {1..70}; do
	sleep 5; strings -a -n 6 "$VARS[1]" | grep -q 'scenario finished' && break
	kill -0 $PID 2>/dev/null || { echo "The game closed early."; break; }
done
strings -a -n 6 "$VARS[1]" | grep -E '^(T[0-9]+\||ERR\|)'
