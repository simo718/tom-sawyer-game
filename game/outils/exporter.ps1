# Fabrique les versions « prêtes à jouer » du jeu (sans Godot) : export/TomSawyer-windows.zip et export/TomSawyer-linux.zip.
# Lancer depuis le dossier game/ :  powershell -ExecutionPolicy Bypass -File outils/exporter.ps1
# Il faut les modèles d'export de Godot 4.7.2 (Éditeur > Gérer les modèles d'export, ou le fichier .tpz officiel).
# Les captures de l'animé (references/) sont hors du dossier game/ : elles ne peuvent pas entrer dans le jeu exporté.

# Godot écrit sa progression sur la sortie d'erreur : ne pas arrêter le script pour ça.
$ErrorActionPreference = "Continue"
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
$racine = (Resolve-Path "$PSScriptRoot\..").Path
Set-Location $racine

foreach ($d in "export\windows", "export\linux") {
    if (Test-Path $d) { Remove-Item -Recurse -Force $d }
    New-Item -ItemType Directory -Force $d | Out-Null
}

& $godot --headless --path . --export-release "Windows Desktop" "export/windows/TomSawyer.exe"
& $godot --headless --path . --export-release "Linux" "export/linux/TomSawyer.x86_64"

# Lanceur de secours : ancien rendu (OpenGL par ANGLE) pour les cartes graphiques où Forward+ ne marche pas.
Set-Content -Encoding ascii "export\windows\TomSawyer-compatibilite.bat" "@echo off`r`nstart `"`" `"%~dp0TomSawyer.exe`" --rendering-method gl_compatibility"

$lisezmoi = @"
Tom Sawyer - fan game (prototype)
https://github.com/simo718/tom-sawyer-game  -  Discord : https://discord.gg/KAG2pttuvv

FR : lancer TomSawyer.exe. Ecran noir ou plantage : TomSawyer-compatibilite.bat (image plus pale).
     Windows peut dire que l'application est inconnue (non signee) : Informations complementaires > Executer quand meme.
EN : run TomSawyer.exe. Black screen or crash: TomSawyer-compatibilite.bat (older renderer, paler image).
     SmartScreen may warn the app is unknown (unsigned): More info > Run anyway.

Clavier : ZQSD/WASD bouger, souris camera, Maj courir, Espace sauter, E parler/peindre, clic droit outil.
Fan game non commercial, non affilie a Nippon Animation. Code MIT, contenus CC BY-NC-SA 4.0.
"@
Set-Content -Encoding utf8 "export\windows\LISEZMOI.txt" $lisezmoi
Set-Content -Encoding utf8 "export\linux\LISEZMOI.txt" ($lisezmoi -replace "TomSawyer.exe", "TomSawyer.x86_64 (chmod +x d'abord)" -replace "TomSawyer-compatibilite.bat", "./TomSawyer.x86_64 --rendering-method gl_compatibility")

foreach ($p in "windows", "linux") {
    $zip = "export\TomSawyer-$p.zip"
    if (Test-Path $zip) { Remove-Item -Force $zip }
    Compress-Archive -Path "export\$p\*" -DestinationPath $zip
    Write-Host ("{0} : {1:N0} Mo" -f $zip, ((Get-Item $zip).Length / 1MB))
}
