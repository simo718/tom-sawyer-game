# Modèle 3D d'un personnage avec Hunyuan3D 2 sur une carte graphique Colab (T4 gratuite), sans quota du site.
# Usage, depuis la racine du projet :
#   .\game\outils\colab\hunyuan_colab.ps1 tom
# Prend references\concept\personnages\<nom>-face.png, -profil.png, -profil-droit.png, -dos.png
# et écrit game\modeles\ia\<nom>-colab.glb (texturé) et <nom>-colab-forme.glb (forme seule, détaillée).
# Première fois : la commande `colab` demande de se connecter au compte Google (lien + code à coller).
param(
    [Parameter(Mandatory = $true)][string]$nom,
    [int]$resolution = 380,
    [int]$faces = 60000,
    [switch]$garder   # ne pas éteindre la machine à la fin (pour enchaîner un autre personnage)
)
$ErrorActionPreference = "Stop"
$colab = Join-Path $env:USERPROFILE ".colab-cli\Scripts\colab.exe"
$ici = $PSScriptRoot
$vues = Join-Path $ici "..\..\..\references\concept\personnages"
$sortie = Join-Path $ici "..\..\modeles\ia"

function Colab { & $colab @args; if ($LASTEXITCODE -ne 0) { throw "colab $($args -join ' ') a échoué" } }

$sessions = & $colab sessions 2>&1 | Out-String
if ($sessions -notmatch "hunyuan") {
    Write-Host "== Création de la machine T4"
    Colab new -s hunyuan --gpu T4
}
Write-Host "== Installation de Hunyuan3D 2 (~10 min la première fois)"
Colab exec -s hunyuan -f "$ici\installer.py" --timeout 0
foreach ($f in "forme.py", "texture.py") { Colab upload -s hunyuan "$ici\$f" "/content/$f" }
foreach ($v in "face", "profil", "profil-droit", "dos") {
    $f = Join-Path $vues "$nom-$v.png"
    if (Test-Path $f) { Colab upload -s hunyuan $f "/content/vues/$nom-$v.png" }
}
Write-Host "== Forme 3D (~6 min)"
Colab exec -s hunyuan -f "$ici\lancer.py" --env "SCRIPT=forme.py" --env "ARGS=$nom $resolution" --timeout 0
Write-Host "== Texture"
Colab exec -s hunyuan -f "$ici\lancer.py" --env "SCRIPT=texture.py" --env "ARGS=$nom $faces" --timeout 0
Colab download -s hunyuan "/content/sortie/$nom-forme.glb" (Join-Path $sortie "$nom-colab-forme.glb")
Colab download -s hunyuan "/content/sortie/$nom-hunyuan.glb" (Join-Path $sortie "$nom-colab.glb")
if (-not $garder) { Write-Host "== Arrêt de la machine"; Colab stop -s hunyuan }
Write-Host "Fini : game\modeles\ia\$nom-colab.glb"
