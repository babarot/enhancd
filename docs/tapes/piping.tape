# Paths piped to cd are offered in the filter (zsh)

Set Shell "zsh"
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
Type "ls -d ~/src/github.com/*/* | cd" Sleep 500ms Enter
Sleep 1.5s
Type@150ms "dot" Sleep 800ms
Enter
Sleep 1s
Type "pwd" Sleep 300ms Enter
Sleep 2.5s
