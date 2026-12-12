# cd ..: go up to any parent at once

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
Type "cd network" Sleep 500ms Enter
Sleep 1s
Type "cd .." Sleep 500ms Enter
Sleep 1.5s
Down@600ms 4
Sleep 600ms
Enter
Sleep 1s
Type "pwd" Sleep 300ms Enter
Sleep 2.5s
