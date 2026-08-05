<# RestoreGameUX.ps1

   Restore Games Explorer on W10 1803+ or W11 hosts, by copying the missing DLL's and reg keys.
   Modified from https://winclassic.net/thread/1089/enable-game-explorer-on-windows

   Change Log:
   - Removed dependency on TrustedInstaller tools like ExecTI, PsExec, or PowerRun to grant install rights.
   - Removed dependency on adding Folder icon to imageres.dll.mun (which breaks W11 Explorer's navigation pane), by switching icon path to gameux.dll.
   - Added MUI support, by extracting local gameux.dll.mui from downloaded Language Packs.
   - Added feature for a clean uninstall.

   garlin@ElevenForum.com
#>

param (
    [Parameter(Mandatory=$false)]
    [switch]$Uninstall
)

$Principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()

if (-not $Principal.IsInRole([Security.Principal.WindowsBuiltInRole] 'Administrator')) {
    $ElevateArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-NoExit', '-File', "`"$PSCommandPath`"")
    if ($Uninstall) { $ElevateArgs += '-Uninstall' }
    Start-Process $([Diagnostics.Process]::GetCurrentProcess().Path) -ArgumentList $ElevateArgs -Verb RunAs
    exit 0
}

$TempFolder = "$env:TEMP\RestoreGameUX"

$7z_URL = 'https://gitlab.com/stdout12/bat-util/-/raw/28560e775cd2623b8360d42a4c4d1f822b13e7df/uup-converter-wimlib/bin'
$7z_exe = "$TempFolder\7z.exe"
$7z_dll = "$TempFolder\7z.dll"

# Backup mirror - https://web.archive.org/web/20240930200950/https://aubymori.github.io/files/gameux.zip
$GameUX_URL = 'https://files.catbox.moe/op1kli.zip'
$GameUX_ZIP = "$TempFolder\gameux.zip"

# https://github.com/abbodi1406/BatUtil/blob/master/W10MUI/Langs/16299-LPs.txt (W10 1709)
$LangPacks = ConvertFrom-Csv @'
    Locale, URL
    ar-sa,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_ab19174d9ab362c6c72f84c0a9650b564c321e02.cab
    bg-bg,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_2bac1aa96055304ce8154568dcd2532df422bc37.cab
    cs-cz,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_c2ad58d3704f06074b24316ca09f329b28a60dd5.cab
    da-dk,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_38cb3dbf64ee7b8ff9bcc3ba418c15bc60e36719.cab
    de-de,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_06eb7bde168ca27d694d85bcde58fe1d9a5284ea.cab
    el-gr,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_1a6003b4fb387ce8d36ec99718bc2fef685ca1cb.cab
    en-gb,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_e23027acbe75972822e5564bfc32838515c41583.cab
    es-es,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_58957f72854f66250ae84c3aa53362dd1976ba90.cab
    es-mx,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_99500abe38833c6499e2d34e95e8093c5a5378e5.cab
    et-ee,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_399b0f72a76cf85857fbfd687b01ea75b63dfa61.cab
    fi-fi,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_2d703f3797bd84031c9fb3aef0687925d2550276.cab
    fr-ca,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_f8ff8608dc2014b6a2ec44459b01a81f04d928a9.cab
    fr-fr,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_56bf1ca2fd8d2ab6bfe207c740962cc70811065b.cab
    he-il,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_267a8bbed3b6734d48968c24a5d8502460acdd88.cab
    hr-hr,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_580fe3b9d89d8b3c975acbe10b2446cae45bfa0a.cab
    hu-hu,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_fbf1da5a34efab11e08ed8459bcdf366e1c6bfe2.cab
    it-it,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_a1635ce5c9fec573b33b4bca2d8384e9da16da51.cab
    ja-jp,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_34e91ea28252ee861a776b4f1ae7afbb5ce0d5cd.cab
    ko-kr,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_94350e7da3f1e5e7c04565d8a3d04a05fb06126b.cab
    lt-lt,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_6515d430044207ae3444c3c08cdc157ee36423c9.cab
    lv-lv,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_ea283d9f236fa6b7b834785cb3eb7ba0cb4e9ebc.cab
    nb-no,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_a7161aeff6d3a481f0873196b97b93251c144fe4.cab
    nl-nl,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_01aaba0416834190f72a2f46c74750af1efbee64.cab
    pl-pl,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_472c622ccfc924fd3fbe268f7ca09e13883c11dc.cab
    pt-br,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_48ef5122c1e8ad782a05c134e4c3244f038a2806.cab
    pt-pt,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_6a2bf227f373920df8de1303ca5a3af332fec93c.cab
    ro-ro,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_2d3de63bac1e7800751888ba6e4dc9f64c34f5bd.cab
    ru-ru,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_6b7cd4f481175b2da9ae2865fc3396ae984c7f77.cab
    sk-sk,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_0d64bf33c5f8d9597065ff373a72ba1c5fdacbb0.cab
    sl-si,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_92edd61c4f2a7751d7abcac0fa88971f56856b3f.cab
    sr-latn-rs,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_5f088fa6b7bb600a0af01b0fa40c55d13ccc7653.cab
    sv-se,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_2c6d05daa8a7bfe71111da06fe3b877ce67d1aba.cab
    th-th,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_ad71d865efe18b90148904573c50f6d51c6ecc1a.cab
    tr-tr,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_2917d79e4cac9220860613715063cd1b5dfa221b.cab
    uk-ua,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_359ac0764562f60587426b8327661e8a11da56ec.cab
    zh-cn,  http://download.windowsupdate.com/c/msdownload/update/software/updt/2017/10/lp_9a5601d7b86f521c0e41bccfeeb5565ce415d008.cab
    zh-tw,  http://download.windowsupdate.com/d/msdownload/update/software/updt/2017/10/lp_dc67ebbb0f66983d2d5a7c44afc55de587c4405b.cab
'@

$InstallReg = @'
Windows Registry Editor Version 5.00

[HKEY_CLASSES_ROOT\CLSID\{06EEE695-542D-46F6-AEAB-FA2F1B2102D3}]
@="GameCleanupHandler Class"

[HKEY_CLASSES_ROOT\CLSID\{06EEE695-542D-46F6-AEAB-FA2F1B2102D3}\InprocServer32]
@="C:\\Windows\\System32\\gameux.dll"
"ThreadingModel"="Both"

[HKEY_CLASSES_ROOT\CLSID\{2e7583c7-7eba-4a1a-8468-d03d28477e6f}]
@="Shell settings migration"

[HKEY_CLASSES_ROOT\CLSID\{2e7583c7-7eba-4a1a-8468-d03d28477e6f}\InProcServer32]
@=hex(2):25,00,53,00,79,00,73,00,74,00,65,00,6d,00,52,00,6f,00,6f,00,74,00,25,\
  00,5c,00,53,00,79,00,73,00,74,00,65,00,6d,00,33,00,32,00,5c,00,6d,00,69,00,\
  67,00,72,00,61,00,74,00,69,00,6f,00,6e,00,5c,00,67,00,61,00,6d,00,65,00,75,\
  00,78,00,6d,00,69,00,67,00,2e,00,64,00,6c,00,6c,00,00,00
"ThreadingModel"="Apartment"

[HKEY_CLASSES_ROOT\CLSID\{6C5CFCDA-1F1A-4c9e-8D65-94771169D0B9}]
@="GameDetails Class"

[HKEY_CLASSES_ROOT\CLSID\{6C5CFCDA-1F1A-4c9e-8D65-94771169D0B9}\InprocServer32]
@="C:\\Windows\\System32\\gameux.dll"
"ThreadingModel"="Apartment"

[HKEY_CLASSES_ROOT\CLSID\{709E2729-F883-441e-A877-ED3CEFC975E6}]
@="ProfileNotifyHandler Class"
"AppID"="{E10F6C3A-F1AE-4adc-AA9D-2FE65525666E}"

[HKEY_CLASSES_ROOT\CLSID\{709E2729-F883-441e-A877-ED3CEFC975E6}\InprocServer32]
@="C:\\Windows\\System32\\gameux.dll"
"ThreadingModel"="Apartment"

[HKEY_CLASSES_ROOT\CLSID\{9A5EA990-3034-4D6F-9128-01F3C61022BC}]
@="GameExplorer Class"

[HKEY_CLASSES_ROOT\CLSID\{9A5EA990-3034-4D6F-9128-01F3C61022BC}\InprocServer32]
@="C:\\Windows\\System32\\gameux.dll"
"ThreadingModel"="Both"

[HKEY_CLASSES_ROOT\CLSID\{9A5EA990-3034-4D6F-9128-01F3C61022BC}\Programmable]

[HKEY_CLASSES_ROOT\CLSID\{CA22F5B1-E06F-4A2B-94FC-21E87FE53781}]
@="GameUpdateTask Class"

[HKEY_CLASSES_ROOT\CLSID\{CA22F5B1-E06F-4A2B-94FC-21E87FE53781}\InprocServer32]
@="C:\\Windows\\System32\\gameux.dll"
"ThreadingModel"="Both"

[HKEY_CLASSES_ROOT\CLSID\{DBC85A2C-C0DC-4961-B6E2-D28B62C11AD4}]
@="GameStatistics Class"

[HKEY_CLASSES_ROOT\CLSID\{DBC85A2C-C0DC-4961-B6E2-D28B62C11AD4}\InprocServer32]
@="C:\\Windows\\System32\\gameux.dll"
"ThreadingModel"="Apartment"

[HKEY_CLASSES_ROOT\CLSID\{E7B2FB72-D728-49B3-A5F2-18EBF5F1349E}]
@="PSFactoryBuffer"

[HKEY_CLASSES_ROOT\CLSID\{E7B2FB72-D728-49B3-A5F2-18EBF5F1349E}\InProcServer32]
@="C:\\Windows\\System32\\gameux.dll"
"ThreadingModel"="Both"

[HKEY_CLASSES_ROOT\CLSID\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}]
@="Games Explorer"
"InfoTip"="Play and Manage Games."
"LocalizedString"=hex(2):40,00,25,00,53,00,79,00,73,00,74,00,65,00,6d,00,52,00,\
  6f,00,6f,00,74,00,25,00,5c,00,73,00,79,00,73,00,74,00,65,00,6d,00,33,00,32,\
  00,5c,00,73,00,68,00,65,00,6c,00,6c,00,33,00,32,00,2e,00,64,00,6c,00,6c,00,\
  2c,00,2d,00,33,00,30,00,35,00,37,00,39,00,00,00
"System.AppUserModel.ID"="Microsoft.Windows.GamesExplorer"
"System.AppUserModel.RelaunchCommand"="%SystemRoot%\\explorer.exe shell:::{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}"
"System.AppUserModel.RelaunchDisplayNameResource"="@%SystemRoot%\\system32\\shell32.dll,-30579"
"System.AppUserModel.RelaunchIconResource"="C:\\Windows\\System32\\gameux.dll,-203"

[HKEY_CLASSES_ROOT\CLSID\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}\DefaultIcon]
@="C:\\Windows\\System32\\gameux.dll,-203"

[HKEY_CLASSES_ROOT\CLSID\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}\InprocServer32]
@="C:\\Windows\\System32\\gameux.dll"
"ThreadingModel"="Apartment"

[HKEY_CLASSES_ROOT\CLSID\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}\Programmable]

[HKEY_CLASSES_ROOT\CLSID\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}\ShellFolder]
"Attributes"=dword:20100130
"FolderValueFlags"=dword:00000000

[HKEY_CLASSES_ROOT\CLSID\{F382DA49-9148-4a22-AF78-C378DFC32D02}]
@="MS_InstalledGameProv Class"

[HKEY_CLASSES_ROOT\CLSID\{F382DA49-9148-4a22-AF78-C378DFC32D02}\InprocServer32]
@="C:\\Windows\\System32\\gameux.dll"
"ThreadingModel"="Both"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{06EEE695-542D-46F6-AEAB-FA2F1B2102D3}]
@="GameCleanupHandler Class"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{06EEE695-542D-46F6-AEAB-FA2F1B2102D3}\InprocServer32]
@="C:\\Windows\\SysWOW64\\gameux.dll"
"ThreadingModel"="Both"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{2e7583c7-7eba-4a1a-8468-d03d28477e6f}]
@="Shell settings migration"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{2e7583c7-7eba-4a1a-8468-d03d28477e6f}\InProcServer32]
@=hex(2):25,00,53,00,79,00,73,00,74,00,65,00,6d,00,52,00,6f,00,6f,00,74,00,25,\
  00,5c,00,53,00,79,00,73,00,74,00,65,00,6d,00,33,00,32,00,5c,00,6d,00,69,00,\
  67,00,72,00,61,00,74,00,69,00,6f,00,6e,00,5c,00,67,00,61,00,6d,00,65,00,75,\
  00,78,00,6d,00,69,00,67,00,2e,00,64,00,6c,00,6c,00,00,00
"ThreadingModel"="Apartment"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{6C5CFCDA-1F1A-4c9e-8D65-94771169D0B9}]
@="GameDetails Class"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{6C5CFCDA-1F1A-4c9e-8D65-94771169D0B9}\InprocServer32]
@="C:\\Windows\\SysWOW64\\gameux.dll"
"ThreadingModel"="Apartment"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{709E2729-F883-441e-A877-ED3CEFC975E6}]
@="ProfileNotifyHandler Class"
"AppID"="{E10F6C3A-F1AE-4adc-AA9D-2FE65525666E}"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{709E2729-F883-441e-A877-ED3CEFC975E6}\InprocServer32]
@="C:\\Windows\\SysWOW64\\gameux.dll"
"ThreadingModel"="Apartment"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{9A5EA990-3034-4D6F-9128-01F3C61022BC}]
@="GameExplorer Class"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{9A5EA990-3034-4D6F-9128-01F3C61022BC}\InprocServer32]
@="C:\\Windows\\SysWOW64\\gameux.dll"
"ThreadingModel"="Both"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{9A5EA990-3034-4D6F-9128-01F3C61022BC}\Programmable]

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{CA22F5B1-E06F-4A2B-94FC-21E87FE53781}]
@="GameUpdateTask Class"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{CA22F5B1-E06F-4A2B-94FC-21E87FE53781}\InprocServer32]
@="C:\\Windows\\SysWOW64\\gameux.dll"
"ThreadingModel"="Both"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{DBC85A2C-C0DC-4961-B6E2-D28B62C11AD4}]
@="GameStatistics Class"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{DBC85A2C-C0DC-4961-B6E2-D28B62C11AD4}\InprocServer32]
@="C:\\Windows\\SysWOW64\\gameux.dll"
"ThreadingModel"="Apartment"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{E7B2FB72-D728-49B3-A5F2-18EBF5F1349E}]
@="PSFactoryBuffer"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{E7B2FB72-D728-49B3-A5F2-18EBF5F1349E}\InProcServer32]
@="C:\\Windows\\SysWOW64\\gameux.dll"
"ThreadingModel"="Both"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}]
@="Games Explorer"
"InfoTip"="Play and Manage Games."
"LocalizedString"=hex(2):40,00,25,00,53,00,79,00,73,00,74,00,65,00,6d,00,52,00,\
  6f,00,6f,00,74,00,25,00,5c,00,73,00,79,00,73,00,74,00,65,00,6d,00,33,00,32,\
  00,5c,00,73,00,68,00,65,00,6c,00,6c,00,33,00,32,00,2e,00,64,00,6c,00,6c,00,\
  2c,00,2d,00,33,00,30,00,35,00,37,00,39,00,00,00
"System.AppUserModel.ID"="Microsoft.Windows.GamesExplorer"
"System.AppUserModel.RelaunchCommand"="%SystemRoot%\\explorer.exe shell:::{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}"
"System.AppUserModel.RelaunchDisplayNameResource"="@%SystemRoot%\\system32\\shell32.dll,-30579"
"System.AppUserModel.RelaunchIconResource"="C:\\Windows\\System32\\gameux.dll,-203"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}\DefaultIcon]
@="C:\\Windows\\System32\\gameux.dll,-203"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}\InprocServer32]
@="C:\\Windows\\SysWOW64\\gameux.dll"
"ThreadingModel"="Apartment"

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}\Programmable]

[HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}\ShellFolder]
"Attributes"=dword:20100130
"FolderValueFlags"=dword:00000000

[HKEY_CLASSES_ROOT\Local Settings\Software\Microsoft\Windows\GameUX\ServiceLocation]
"Games"="127.0.0.1"

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Desktop\NameSpace\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}]
"Removal Message"="@gameux.dll,-10038"

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{CAC52C1A-B53D-4edc-92D7-6B2E8AC19434}]
"Name"="Games"
"Category"=dword:00000001
"ParsingName"="::{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}"

[HKEY_LOCAL_MACHINE\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\explorer\FolderDescriptions\{CAC52C1A-B53D-4edc-92D7-6B2E8AC19434}]
"Name"="Games"
"Category"=dword:00000001
"ParsingName"="::{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}"

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\GameNewsFiles]
@="{06EEE695-542D-46F6-AEAB-FA2F1B2102D3}"
"Autorun"=dword:00000001
"IconPath"="C:\\Windows\\System32\\gameux.dll,-203"
"Priority"=dword:000000c8

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\GameStatisticsFiles]
@="{06EEE695-542D-46F6-AEAB-FA2F1B2102D3}"
"Autorun"=dword:00000001
"IconPath"="C:\\Windows\\System32\\gameux.dll,-203"
"Priority"=dword:000000c8

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\GameUpdateFiles]
@="{06EEE695-542D-46F6-AEAB-FA2F1B2102D3}"
"Autorun"=dword:00000001
"IconPath"="C:\\Windows\\System32\\gameux.dll,-203"
"Priority"=dword:000000c8

[HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Explorer\Desktop\NameSpace\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}]
"Removal Message"="@gameux.dll,-10038"

[HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\GameNewsFiles]
@="{06EEE695-542D-46F6-AEAB-FA2F1B2102D3}"
"Autorun"=dword:00000001
"IconPath"="C:\\Windows\\SysWOW64\\gameux.dll,-203"
"Priority"=dword:000000c8

[HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\GameStatisticsFiles]
@="{06EEE695-542D-46F6-AEAB-FA2F1B2102D3}"
"Autorun"=dword:00000001
"IconPath"="C:\\Windows\\SysWOW64\\gameux.dll,-203"
"Priority"=dword:000000c8

[HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\GameUpdateFiles]
@="{06EEE695-542D-46F6-AEAB-FA2F1B2102D3}"
"Autorun"=dword:00000001
"IconPath"="C:\\Windows\\SysWOW64\\gameux.dll,-203"
"Priority"=dword:000000c8

[HKEY_LOCAL_MACHINE\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers]
"C:\\Program Files\\Microsoft Games\\Inkball\\inkball.exe"="VISTARTM HIGHDPIAWARE"

[HKEY_LOCAL_MACHINE\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers]
"C:\\Program Files\\Microsoft Games\\3D_Pinball\\Pinball.exe"="VISTARTM HIGHDPIAWARE"

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{fe169aec-4ac3-4d77-b234-0e92054001b6}]
"Title"="Chess"
"BoxArt"="C:\\Program Files\\Microsoft Games\\Chess\\ChessMCE.png"
"IsSigned"=dword:00000001
"ConfigInstallType"="2"
"ConfigApplicationPath"="C:\\Program Files\\Microsoft Games\\Chess\\"
"ConfigGDFBinaryPath"="C:\\Program Files\\Microsoft Games\\Chess\\chess.exe"
"AppExePath"="C:\\Program Files\\Microsoft Games\\Chess\\chess.exe"
"FullAppExePath"="C:\\Program Files\\Microsoft Games\\Chess\\chess.exe"
"ApplicationId"="{5fc93d83-63ff-410a-9a4e-26339b08aa6b}"
"GDFVersion"=dword:00000002

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{4751aa46-43b8-488a-8821-5ac3a0a97332}]
"Title"="Free Cell"
"BoxArt"="C:\\Program Files\\Microsoft Games\\FreeCell\\FreeCellMCE.png"
"IsSigned"=dword:00000001
"ConfigInstallType"="2"
"ConfigApplicationPath"="C:\\Program Files\\Microsoft Games\\FreeCell\\"
"ConfigGDFBinaryPath"="C:\\Program Files\\Microsoft Games\\FreeCell\\FreeCell.exe"
"AppExePath"="C:\\Program Files\\Microsoft Games\\FreeCell\\FreeCell.exe"
"FullAppExePath"="C:\\Program Files\\Microsoft Games\\FreeCell\\FreeCell.exe"
"ApplicationId"="{eddaf4cf-17cc-44bc-927e-93a8b75c894a}"
"GDFVersion"=dword:00000002

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{2b534ee2-8bae-45de-87fc-601d39176f4c}]
"Title"="Hearts"
"BoxArt"="C:\\Program Files\\Microsoft Games\\Hearts\\HeartsMCE.png"
"IsSigned"=dword:00000001
"ConfigInstallType"="2"
"ConfigApplicationPath"="C:\\Program Files\\Microsoft Games\\Hearts\\"
"ConfigGDFBinaryPath"="C:\\Program Files\\Microsoft Games\\Hearts\\Hearts.exe"
"AppExePath"="C:\\Program Files\\Microsoft Games\\Hearts\\Hearts.exe"
"FullAppExePath"="C:\\Program Files\\Microsoft Games\\Hearts\\Hearts.exe"
"ApplicationId"="{0dec8bf7-4afd-4421-9b46-3f72400fa993}"
"GDFVersion"=dword:00000002

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{1fdae25a-f449-45c5-bfd6-dc5b4c5e533e}]
"Title"="Mahjong"
"BoxArt"="C:\\Program Files\\Microsoft Games\\Mahjong\\MahjongMCE.png"
"IsSigned"=dword:00000001
"ConfigInstallType"="2"
"ConfigApplicationPath"="C:\\Program Files\\Microsoft Games\\Mahjong\\"
"ConfigGDFBinaryPath"="C:\\Program Files\\Microsoft Games\\Mahjong\\Mahjong.exe"
"AppExePath"="C:\\Program Files\\Microsoft Games\\Mahjong\\Mahjong.exe"
"FullAppExePath"="C:\\Program Files\\Microsoft Games\\Mahjong\\Mahjong.exe"
"ApplicationId"="{e1529dd8-838f-4274-a7cd-9eedfa6ce019}"
"GDFVersion"=dword:00000002

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{5311e4e7-9127-4236-9133-51c5ad4b459d}]
"Title"="Mine Sweeper"
"IsSigned"=dword:00000001
"ConfigInstallType"="2"
"ConfigApplicationPath"="C:\\Program Files\\Microsoft Games\\Minesweeper\\"
"ConfigGDFBinaryPath"="C:\\Program Files\\Microsoft Games\\Minesweeper\\Minesweeper.exe"
"AppExePath"="C:\\Program Files\\Microsoft Games\\Minesweeper\\Minesweeper.exe"
"FullAppExePath"="C:\\Program Files\\Microsoft Games\\Minesweeper\\Minesweeper.exe"
"ApplicationId"="{d5741057-a170-46d7-baac-89257a8e4dcc}"
"GDFVersion"=dword:00000002

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{9e6e3ac5-2c76-4cd7-933c-3c0b0f844f67}]
"Title"="Purble Place"
"IsSigned"=dword:00000001
"ConfigInstallType"="2"
"ConfigApplicationPath"="C:\\Program Files\\Microsoft Games\\Purble Place\\"
"ConfigGDFBinaryPath"="C:\\Program Files\\Microsoft Games\\Purble Place\\PurblePlace.exe"
"AppExePath"="C:\\Program Files\\Microsoft Games\\Purble Place\\PurblePlace.exe"
"FullAppExePath"="C:\\Program Files\\Microsoft Games\\Purble Place\\PurblePlace.exe"
"ApplicationId"="{5a51bd07-f76a-434d-a46e-9de0303790a2}"
"GDFVersion"=dword:00000002

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{250ad8c0-7272-4b2b-9a34-27daabfd6c5c}]
"Title"="Solitaire"
"BoxArt"="C:\\Program Files\\Microsoft Games\\Solitaire\\SolitaireMCE.png"
"IsSigned"=dword:00000001
"ConfigInstallType"="2"
"ConfigApplicationPath"="C:\\Program Files\\Microsoft Games\\Solitaire\\"
"ConfigGDFBinaryPath"="C:\\Program Files\\Microsoft Games\\Solitaire\\Solitaire.exe"
"AppExePath"="C:\\Program Files\\Microsoft Games\\Solitaire\\Solitaire.exe"
"FullAppExePath"="C:\\Program Files\\Microsoft Games\\Solitaire\\Solitaire.exe"
"ApplicationId"="{b2b430aa-0adb-4dd9-a5b1-144bfcf542ea}"
"GDFVersion"=dword:00000002

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{deb2c4d6-f5cf-4511-8527-8d7462db399e}]
"Title"="Spider Solitaire"
"BoxArt"="C:\\Program Files\\Microsoft Games\\SpiderSolitaire\\SpiderSolitaireMCE.png"
"IsSigned"=dword:00000001
"ConfigInstallType"="2"
"ConfigApplicationPath"="C:\\Program Files\\Microsoft Games\\SpiderSolitaire\\"
"ConfigGDFBinaryPath"="C:\\Program Files\\Microsoft Games\\SpiderSolitaire\\SpiderSolitaire.exe"
"AppExePath"="C:\\Program Files\\Microsoft Games\\SpiderSolitaire\\SpiderSolitaire.exe"
"FullAppExePath"="C:\\Program Files\\Microsoft Games\\SpiderSolitaire\\SpiderSolitaire.exe"
"ApplicationId"="{f77d3d77-70ba-4cff-96f2-8beed1236ea9}"
"GDFVersion"=dword:00000002

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{40C8B8B8-EEA1-4C19-B181-D4E3CA5EE05C}]
"Title"="InkBall"
"IsSigned"=dword:00000001
"ConfigInstallType"="3"
"ConfigApplicationPath"="C:\\Program Files\\Microsoft Games\\Inkball\\"
"ConfigGDFBinaryPath"="C:\\Program Files\\Microsoft Games\\Inkball\\inkball.exe"
"Description"="InkBall is a computer game that is included with Windows XP Tablet PC Edition 2005 and the Home Premium, Business, Enterprise and Ultimate editions of Windows Vista. It employs the use of a stylus or mouse to draw lines to direct balls into holes of corresponding colors. On Windows XP Tablet PC Edition, a pen tablet was required to play the game properly, as the mouse cursor was not visible inside the game window. However, pressing Alt twice while playing the game will cause the mouse cursor to show up. In Windows Vista, it can also be played using the mouse."
"AppExePath"="C:\\Program Files\\Microsoft Games\\Inkball\\inkball.exe"
"FullAppExePath"="C:\\Program Files\\Microsoft Games\\Inkball\\inkball.exe"
"ApplicationId"="{0dd24ed2-f857-4283-a151-98609aec7c1b}"
"GDFVersion"=dword:00000001
"Genre"="Action"
"DeveloperName"="Microsoft Corporation"
"PublisherName"="Microsoft Corporation"
"PublisherUrl"="http://www.microsoft.com"
"BoxArt"="C:\\Program Files\\Microsoft Games\\Inkball\\BoxArt.png"
"HomePage"="https://web.archive.org/web/20110226215412id_/http://www.microsoft.com/windowsxp/using/tabletpc/learnmore/vanwest_03july15ib.mspx"

[HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{54cd1998-6ef8-4715-af2f-6a39f8ede66d}]
"Title"="Space Cadet Pinball"
"IsSigned"=dword:00000001
"ConfigInstallType"="3"
"ConfigApplicationPath"="C:\\Program Files\\Microsoft Games\\3D_Pinball\\"
"ConfigGDFBinaryPath"="C:\\Program Files\\Microsoft Games\\3D_Pinball\\Pinball.exe"
"AppExePath"="C:\\Program Files\\Microsoft Games\\3D_Pinball\\Pinball.exe"
"FullAppExePath"="C:\\Program Files\\Microsoft Games\\3D_Pinball\\Pinball.exe"
"ApplicationId"="{422a3727-5968-4ac0-ba89-45ce6b571e44}"
"GDFVersion"=dword:00000003
"Genre"="Action"
"DeveloperName"="Microsoft Corporation"
"PublisherName"="Microsoft Corporation"
"PublisherUrl"="http://www.microsoft.com"
"BoxArt"="C:\\Program Files\\Microsoft Games\\3D_Pinball\\BoxArt.png"
'@

$UninstallReg = @'
Windows Registry Editor Version 5.00

[-HKEY_CLASSES_ROOT\CLSID\{06EEE695-542D-46F6-AEAB-FA2F1B2102D3}]

[-HKEY_CLASSES_ROOT\CLSID\{2e7583c7-7eba-4a1a-8468-d03d28477e6f}]

[-HKEY_CLASSES_ROOT\CLSID\{6C5CFCDA-1F1A-4c9e-8D65-94771169D0B9}]

[-HKEY_CLASSES_ROOT\CLSID\{709E2729-F883-441e-A877-ED3CEFC975E6}]

[-HKEY_CLASSES_ROOT\CLSID\{9A5EA990-3034-4D6F-9128-01F3C61022BC}]

[-HKEY_CLASSES_ROOT\CLSID\{CA22F5B1-E06F-4A2B-94FC-21E87FE53781}]

[-HKEY_CLASSES_ROOT\CLSID\{DBC85A2C-C0DC-4961-B6E2-D28B62C11AD4}]

[-HKEY_CLASSES_ROOT\CLSID\{E7B2FB72-D728-49B3-A5F2-18EBF5F1349E}]

[-HKEY_CLASSES_ROOT\CLSID\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}]

[-HKEY_CLASSES_ROOT\CLSID\{F382DA49-9148-4a22-AF78-C378DFC32D02}]

[-HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{06EEE695-542D-46F6-AEAB-FA2F1B2102D3}]

[-HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{2e7583c7-7eba-4a1a-8468-d03d28477e6f}]

[-HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{6C5CFCDA-1F1A-4c9e-8D65-94771169D0B9}]

[-HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{709E2729-F883-441e-A877-ED3CEFC975E6}]

[-HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{9A5EA990-3034-4D6F-9128-01F3C61022BC}]

[-HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{CA22F5B1-E06F-4A2B-94FC-21E87FE53781}]

[-HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{DBC85A2C-C0DC-4961-B6E2-D28B62C11AD4}]

[-HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{E7B2FB72-D728-49B3-A5F2-18EBF5F1349E}]

[-HKEY_CLASSES_ROOT\WOW6432Node\CLSID\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}]

[-HKEY_CLASSES_ROOT\Local Settings\Software\Microsoft\Windows\GameUX\ServiceLocation]

[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Desktop\NameSpace\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}]

[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FolderDescriptions\{CAC52C1A-B53D-4edc-92D7-6B2E8AC19434}]

[-HKEY_LOCAL_MACHINE\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\explorer\FolderDescriptions\{CAC52C1A-B53D-4edc-92D7-6B2E8AC19434}]

[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\GameNewsFiles]

[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\GameStatisticsFiles]

[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\GameUpdateFiles]

[-HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Explorer\Desktop\NameSpace\{ED228FDF-9EA8-4870-83b1-96b02CFE0D52}]

[-HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\GameNewsFiles]

[-HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\GameStatisticsFiles]

[-HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\GameUpdateFiles]

[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{fe169aec-4ac3-4d77-b234-0e92054001b6}]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{4751aa46-43b8-488a-8821-5ac3a0a97332}]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{2b534ee2-8bae-45de-87fc-601d39176f4c}]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{1fdae25a-f449-45c5-bfd6-dc5b4c5e533e}]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{5311e4e7-9127-4236-9133-51c5ad4b459d}]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{9e6e3ac5-2c76-4cd7-933c-3c0b0f844f67}]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{250ad8c0-7272-4b2b-9a34-27daabfd6c5c}]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{deb2c4d6-f5cf-4511-8527-8d7462db399e}]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{40C8B8B8-EEA1-4C19-B181-D4E3CA5EE05C}]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\{54cd1998-6ef8-4715-af2f-6a39f8ede66d}]
[-HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games]
'@

function Download-MUI {
    param (
        [Parameter(Mandatory=$true)]
        [string]$Locale
    )

    $URL = ($LangPacks | where { $_.Locale -eq $Locale }).URL

    if ($URL -eq $null) {
        return
    }

    $Locale = $Locale.Substring(0,3) + $Locale.Substring(3,2).ToUpper()

    "Downloading $Locale Language Pack"
    $CAB_File = "$TempFolder\${Locale}.cab"
    Invoke-WebRequest -UseBasicParsing -Uri $URL -OutFile $CAB_File

    $File = ((& $7z_exe l $CAB_File | where { $_ -like "*amd64*gameux.dll.mui" }) -split ' ')[-1]

    & $7z_exe -aoa e $CAB_File $File -o"$TempFolder\files\System32\$Locale" | Out-Null
    & $7z_exe -aoa e $CAB_File $File -o"$TempFolder\files\SysWOW64\$Locale" | Out-Null
}

# https://www.tiraniddo.dev/2019/09/the-art-of-becoming-trustedinstaller.html
function RunScriptBlockAsTI {
    param (
        [Parameter(Mandatory=$true)]
        [scriptblock]$ScriptBlock
    )

    # Create scheduled task
    $TaskName = (New-Guid).Guid
    $SchedulerPath = '\Microsoft\Windows\PowerShell\ScheduledJobs'

    Register-ScheduledJob -Name $TaskName -ScriptBlock $ScriptBlock | Out-Null
    $Principal = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\Administrator"
    Set-ScheduledTask -TaskPath $SchedulerPath -TaskName $TaskName -Principal $Principal | Out-Null

    $Service = New-Object -ComObject 'Schedule.Service'
    $Service.Connect()

    # Invoke task as TI
    $User = 'NT SERVICE\TrustedInstaller'
    $Folder = $Service.GetFolder($SchedulerPath)
    $Task = $Folder.GetTask($TaskName)

    $Task.RunEx($null,0,0,$User) | Out-Null

    # Wait for task completion, or timed out
    $Timeout = 60
    $Timer = [Diagnostics.Stopwatch]::StartNew()

    while (((Get-ScheduledTask -TaskName $TaskName).State -ne 'Ready') -and ($Timer.Elapsed.TotalSeconds -lt $Timeout)) {
        Start-Sleep -Seconds 1
    }

    $Timer.Stop()

    # Remove scheduled task
    Unregister-ScheduledJob $TaskName -Confirm:$false | Out-Null
}

if (-not $Uninstall) {
    try {
        $null = New-Item -Path $TempFolder -ItemType Directory -Force
    }
    catch {
        $_.Exception.Message
        exit 1
    }

    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'

    try {
        'Downloading 7z.exe'
        Invoke-WebRequest -UseBasicParsing -Uri "$7z_URL/7z.exe" -OutFile $7z_exe
        Invoke-WebRequest -UseBasicParsing -Uri "$7z_URL/7z.dll" -OutFile $7z_dll

        'Downloading GameUX.zip'
        Invoke-WebRequest -UseBasicParsing -Uri $GameUX_URL -OutFile $GameUX_ZIP

        & $7z_exe -r -aoa x $GameUX_ZIP files -o"$TempFolder" | Out-Null
    }
    catch {
        $_.Exception.Message
        exit 1
    }

    foreach ($Locale in ((Get-WmiObject -Class Win32_OperatingSystem).MUILanguages | where { $_ -ne 'en-US' })) {
        Download-MUI $Locale
    }

    $InstallReg | Set-Content -Encoding Unicode "$TempFolder\install.reg"

    'Installing Games Explorer...'
    $ScriptBlock = [scriptblock]::Create("Copy-Item $TempFolder\files\System32\* -Destination C:\Windows\System32 -Recurse -Force; Copy-Item $TempFolder\files\SysWOW64\* -Destination C:\Windows\SysWOW64 -Recurse -Force; & reg import $TempFolder\install.reg")
    RunScriptBlockAsTI -ScriptBlock $ScriptBlock

    Remove-Item -Recurse $TempFolder -Force -Confirm:$false

    foreach ($User in ((Get-CimInstance -ClassName Win32_ComputerSystem).UserName | Split-Path -Leaf)) {
        $SID = (Get-WmiObject -Namespace root/cimv2 -Class Win32_UserAccount -Filter "LocalAccount=True AND Name='$User'").SID
        $UserProfile = (Get-WmiObject -Namespace root/cimv2 -Class Win32_UserProfile -Filter "SID='$SID'").LocalPath

        $ShortcutPath = "$UserProfile\Desktop\Games Explorer.lnk"

        $objShell = New-Object -ComObject ('WScript.Shell')
        $Shortcut = $objShell.CreateShortcut($ShortcutPath)
        $Shortcut.TargetPath = 'C:\Windows\explorer.exe'
        $Shortcut.Arguments = 'shell:games'
        $Shortcut.IconLocation = 'C:\Windows\System32\gameux.dll,0'
        $Shortcut.Description = 'Play and Manage Games.'
        $Shortcut.Save()
    }

    if (Test-Path "$PSScriptRoot\Missing_Games\Inkball") {
        Move-Item -Path "$PSScriptRoot\Missing_Games\Inkball" -Destination "$env:ProgramFiles\Microsoft Games\Inkball" -Force -Confirm:$false
    }

    if (Test-Path "$PSScriptRoot\Missing_Games\3D_Pinball") {
        Move-Item -Path "$PSScriptRoot\Missing_Games\3D_Pinball" -Destination "$env:ProgramFiles\Microsoft Games\3D_Pinball" -Force -Confirm:$false
    }

    $games = @(
        @{ Guid = '{fe169aec-4ac3-4d77-b234-0e92054001b6}'; Exe = 'C:\Program Files\Microsoft Games\Chess\chess.exe' },
        @{ Guid = '{4751aa46-43b8-488a-8821-5ac3a0a97332}'; Exe = 'C:\Program Files\Microsoft Games\FreeCell\FreeCell.exe' },
        @{ Guid = '{2b534ee2-8bae-45de-87fc-601d39176f4c}'; Exe = 'C:\Program Files\Microsoft Games\Hearts\Hearts.exe' },
        @{ Guid = '{1fdae25a-f449-45c5-bfd6-dc5b4c5e533e}'; Exe = 'C:\Program Files\Microsoft Games\Mahjong\Mahjong.exe' },
        @{ Guid = '{5311e4e7-9127-4236-9133-51c5ad4b459d}'; Exe = 'C:\Program Files\Microsoft Games\Minesweeper\Minesweeper.exe' },
        @{ Guid = '{9e6e3ac5-2c76-4cd7-933c-3c0b0f844f67}'; Exe = 'C:\Program Files\Microsoft Games\Purble Place\PurblePlace.exe' },
        @{ Guid = '{250ad8c0-7272-4b2b-9a34-27daabfd6c5c}'; Exe = 'C:\Program Files\Microsoft Games\Solitaire\Solitaire.exe' },
        @{ Guid = '{deb2c4d6-f5cf-4511-8527-8d7462db399e}'; Exe = 'C:\Program Files\Microsoft Games\SpiderSolitaire\SpiderSolitaire.exe' },
        @{ Guid = '{40C8B8B8-EEA1-4C19-B181-D4E3CA5EE05C}'; Exe = 'C:\Program Files\Microsoft Games\Inkball\inkball.exe' },
        @{ Guid = '{54cd1998-6ef8-4715-af2f-6a39f8ede66d}'; Exe = 'C:\Program Files\Microsoft Games\3D_Pinball\Pinball.exe' } # this one is broken for some reason
    )

    $baseDir = "$env:ProgramData\Microsoft\Windows\GameExplorer"
    # $baseDir = "$env:APPDATA\Microsoft\Windows\GameExplorer"
    $objShell = New-Object -ComObject ('WScript.Shell')

    foreach ($g in $games) {
        if (-not (Test-Path $g.Exe)) {
            # Write-Warning "Skipping $($g.Guid): exe not found at $($g.Exe)"
            continue
        }

        $taskDir = Join-Path $baseDir "$($g.Guid)\PlayTasks\0"
        if (-not (Test-Path $taskDir)) {
            New-Item -ItemType Directory -Path $taskDir -Force | Out-Null
        }

        $targetRegPath = "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\$($g.Guid)\PlayTasks\0"

        & reg.exe add $targetRegPath /v "Name" /t REG_SZ /d "Play" /f /reg:64 | Out-Null
        & reg.exe add $targetRegPath /v "Path" /t REG_SZ /d "$($g.Exe)" /f /reg:64 | Out-Null

        $lnkPath = Join-Path $taskDir 'Play.lnk'
        $shortcut = $objShell.CreateShortcut($lnkPath)
        $shortcut.TargetPath = $g.Exe
        $shortcut.WorkingDirectory = Split-Path $g.Exe -Parent
        $shortcut.Save()

        # Write-Host "Created PlayTask for $($g.Guid) -> $($g.Exe)"
    }
    'Done.'

    & start explorer shell:games

    if ((Get-ChildItem 'C:\Windows\Performance\WinSAT\DataStore').Count -eq 0) {
        & winsat formal
    }
}
else {
    (New-Object -ComObject Shell.Application).Windows() | where { $_.LocationName -eq 'Games' } | foreach { $_.Quit() }
    Remove-Item "C:\Users\*\Desktop\Games Explorer.lnk" -Confirm:$false

    $Files = 'C:\Windows\System32\gameux.dll,C:\Windows\System32\GameUXLegacyGDFs.dll,C:\Windows\System32\migration\gameuxmig.dll,C:\Windows\SysWOW64\gameux.dll,C:\Windows\SysWOW64\migration\gameuxmig.dll'

    $UninstallReg | Set-Content -Encoding Unicode "$env:Temp\uninstall.reg"

    'Uninstalling Games Explorer...'
    $ScriptBlock = [scriptblock]::Create("Remove-Item $Files -Force; Remove-Item C:\Windows\System32\*\gameux.dll.mui -Force; Remove-Item C:\Windows\SysWOW64\*\gameux.dll.mui -Force; & reg import $env:Temp\uninstall.reg")
    RunScriptBlockAsTI -ScriptBlock $ScriptBlock

    Remove-Item "$env:Temp\uninstall.reg" -Confirm:$false
    'Done.'
}