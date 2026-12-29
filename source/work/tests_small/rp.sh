#!/bin/bash
# rp.sh "id C S MK secs [SEX]" ... : до 3 сразу, итог сеткой
printf '%s\n' "$@" | xargs -P3 -I{} bash -c 'set -- {}; MK=$4 HS=${HS:-10} SEX=$6 bash /tmp/s/rr.sh $1 $2 $3 $3 $5'
