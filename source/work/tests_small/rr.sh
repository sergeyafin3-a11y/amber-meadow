# rr.sh id C SS SE [secs] : снимки шага истории в фоне
cd /tmp; cp /tmp/s/sg.gd /tmp/s/sg_$1.gd; rm -f /tmp/n/v$1[0-9]_*.png
SHOT=1 PRE=v$1 C0=$2 C1=$2 SS=$3 SE=$4 FF=6 RES=640x360 N=60 timeout $((${5:-110}+8)) bash /root/work/scripts/play.sh /root/game /tmp/s/sg_$1.gd ${5:-110} --play > /tmp/n/v$1.log 2>&1; echo done >> /tmp/n/v$1.log
