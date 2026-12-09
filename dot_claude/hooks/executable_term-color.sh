#!/bin/sh
# Tint the iTerm2 background by Claude session state.
# Usage: term-color.sh working|attention|done|reset
# Hooks have no controlling terminal, so write to the first ancestor's tty.
[ "$TERM_PROGRAM" = iTerm.app ] || exit 0

case $1 in
  working)   seq='\033]11;#1b2230\007' ;;
  attention) seq='\033]11;#3a2c12\007' ;;
  done)      seq='\033]11;#16281c\007' ;;
  *)         seq='\033]111\007' ;;
esac

pid=$$
while [ "${pid:-1}" -gt 1 ]; do
  tty=$(ps -o tty= -p "$pid" | tr -d ' ')
  case $tty in
    ''|'??') pid=$(ps -o ppid= -p "$pid" | tr -d ' ') ;;
    *) printf "$seq" 2>/dev/null >"/dev/$tty"; break ;;
  esac
done
exit 0
