# A custom option from config.ltsv: -G offers the repositories of ghq

Set Shell "bash"
Set FontSize 22
Set Width 1200
Set Height 640
Set Padding 24
Set WindowBar ""
Set TypingSpeed 70ms

Hide
Type "source /data/setup.sh && clear" Enter
Sleep 1s
Show

Sleep 800ms
Type "cd --help" Sleep 500ms Enter
Sleep 2.5s
Type "cd -G" Sleep 500ms Enter
Sleep 1.5s
Type@150ms "infra" Sleep 800ms
Enter
Sleep 1s
Type "pwd" Sleep 300ms Enter
Sleep 2.5s
