# Reconstruit Tom « hybride » de A à Z (bible DA, P2) : visage, corps, squelette, animations, puis import Godot.
# Usage : powershell -File game/outils/construire_tom_da.ps1
$ErrorActionPreference = "Stop"
$R = (Resolve-Path "$PSScriptRoot\..\..").Path
$BL = "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe"
$GODOT = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
$T = "$R\travail\tom_da"; New-Item -ItemType Directory -Force $T | Out-Null
python "$R\game\outils\dessiner_visage.py" "$R\game\modeles\tom_da_visage.png" "$T\visage_apercu.png"
& $BL -b --factory-startup -P "$R\game\outils\blender\tom_da.py" -- "$T\maillage.blend" "$T\apercu"
& $BL -b --factory-startup -P "$R\game\outils\blender\rig_auto.py" -- --poids=parties "$R\game\modeles\ia\mixamo\tom-squelette.fbx" "$T\maillage.blend" "$R\game\modeles\ia\tom_da\reperes.json" "$T\squelette.blend" "$T\rig"
& $BL -b --factory-startup -P "$R\game\outils\blender\assembler_mixamo.py" -- "$T\squelette.blend" "$R\game\modeles\ia\mixamo\tom-anims" "$R\game\modeles\tom_da.glb" "$T\asm"
& $GODOT --path "$R\game" --headless --import
try { git -C $R checkout game/project.godot *> $null } catch {}
Write-Host "Tom hybride reconstruit : game/modeles/tom_da.glb"
