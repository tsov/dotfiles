Output demo.gif

Set Shell zsh
Set Theme "GruvboxDarkHard"
Set FontFamily "Hack Nerd Font"
Set FontSize 17
Set Width 1200
Set Height 720
Set Padding 24
Set TypingSpeed 50ms

# vhs starts zsh with --no-rcs, so load the config by hand and work in a throwaway clone
Hide
Type "source ~/.zshenv; source $ZDOTDIR/.zprofile; source $ZDOTDIR/.zshrc" Enter
Type "rm -rf /tmp/demo && git clone -q . /tmp/demo && cd /tmp/demo && git config core.pager 'delta --paging=never' && clear" Enter
Sleep 1s
Show

Sleep 500ms
Type "ll" Enter
Sleep 2.5s

Type "cd g" Tab
Sleep 2.5s
Escape
Sleep 500ms
Ctrl+U
Sleep 500ms

Type "clear" Enter
Sleep 300ms
Type "bat --line-range 1:16 install.sh" Enter
Sleep 3s

Hide
Type "sed -i '' -e 's/^font-size = 18/font-size = 16/' -e 's/^cursor-style-blink = false/cursor-style-blink = true/' ghostty/.config/ghostty/config && clear" Enter
Sleep 300ms
Show

Type "git diff" Enter
Sleep 3.5s

Hide
Type "cd / && rm -rf /tmp/demo" Enter
Show
