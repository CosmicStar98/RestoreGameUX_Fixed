GAME EXPLORER RESTORED!
working on the latest version of windows 11!

I DID NOT MAKE MOST OF THIS! ALL CREDIT GOES TO THEIR ORIGINAL CREATORS!
I MERELY FIXED A FEW PROBLEMS!!


---< INSTRUCTIONS >--------------------------------

download https://win7games.com/download/Windows7Games_for_Windows_11_10_8.zip and extract it
install the setup executable from "Windows7Games_for_Windows_11_10_8.zip" (leave all the checkboxes within the installer as is) then execute "INSTALL.bat" and wait for it to finish.

to uninstall game explorer, execute "UNINSTALL.bat" and wait for it to finish.

---< NOTES >---------------------------------------

gameux.zip is provided here incase the file host for it within RestoreGameUX.ps1 is offline, and so users may snoop through it to
ensure that there is nothing malicious about it. (SHA-256: df192a2876b44f7a705beb4f5b96ff0a033c3a61c9cbd470f6866c9120239d63)

navigating the ui with the mouse can be a little bit laggy. i suggest using the arrow keys and enter key to navigate;
since that's faster for some reason...

after installing and restarting you can open games explorer by either entering this into the run dialog (no quotes):
"shell:::{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}" or "shell:games"

...or by naming a folder this (no quotes):
"Games.{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}"


manage_games.psm1 is a utility made for working around an issue where modern windows releases appear to have broken the
shortcut drag and drop functionality to add new games.

optionally you can supply -AllUsers to add or remove a game for all users. This usually has permission issues so it isn't recommended.

to use it, simply write a line within "add_games.ps1" like so:

--< BEGIN CODE BLOCK >----------------

# to add a game do this
# -AllUsers is optional. in most cases you want to not use it
# sometimes an application will have its game metadata stored in a different binary
# use the "Game Explorer Manager.exe" gui to change the value of "ConfigGDFBinaryPath" if that is the case. it is quite old and barely works in windows 11.
# if it doesn't want to work for you, open regedit and navigate to "Computer\HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games" and snoop around until you find the game you're looking for, then you can manually configure all the details about your game there.
Add-LegacyGame -Title "My Game" -ExePath "C:\Games\MyGame\Game.exe" -AllUsers

# or to remove a game do this
Remove-LegacyGame -InstanceGuid "{GUID}"

--< END CODE BLOCK >------------------

Then finally, save your changes, then execute "add_games.bat" in command prompt.