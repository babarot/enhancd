# The README's demo: pick from the visited dirs, narrow by name, go back up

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
Type "cd" Sleep 500ms Enter
Sleep 1.2s
Type@150ms "web" Sleep 800ms
Enter
Sleep 1s
Type "cd docs" Sleep 500ms Enter
Sleep 1.5s
Down@600ms 1
Sleep 600ms
Enter
Sleep 1s
Type "cd .." Sleep 500ms Enter
Sleep 1.5s
Down@600ms 1
Sleep 600ms
Enter
Sleep 1s
Type "pwd" Sleep 300ms Enter
Sleep 2.5s
