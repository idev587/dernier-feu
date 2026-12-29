# Installe Dernier Feu. A lancer une seule fois : ensuite, l'icone du bureau suffit.
#  1. telecharge le moteur de jeu Godot depuis sa page officielle sur GitHub
#  2. copie le jeu dans  AppData\Local\DernierFeu
#  3. met une icone sur le bureau et lance le jeu

$ErrorActionPreference = 'Stop'
$adresse = 'https://github.com/godotengine/godot/releases/download/4.6.3-stable/Godot_v4.6.3-stable_win64.exe.zip'
$dossier = Join-Path $env:LOCALAPPDATA 'DernierFeu'
$moteur = Join-Path $dossier 'Dernier Feu.exe'
$lanceur = Join-Path $dossier 'lanceur.pck'

try {
    New-Item -ItemType Directory -Force -Path $dossier | Out-Null

    if (-not (Test-Path -LiteralPath $moteur)) {
        Write-Host ''
        Write-Host '  Telechargement du moteur de jeu (une seule fois)...'
        Write-Host ''
        $temporaire = Join-Path ([IO.Path]::GetTempPath()) 'DernierFeu-installation'
        if (Test-Path -LiteralPath $temporaire) { Remove-Item -LiteralPath $temporaire -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $temporaire | Out-Null
        $zip = Join-Path $temporaire 'godot.zip'

        curl.exe -L --fail --progress-bar -o $zip $adresse
        if ($LASTEXITCODE -ne 0) { throw 'Le telechargement a echoue. Verifie ta connexion et relance Installer.bat.' }

        Expand-Archive -LiteralPath $zip -DestinationPath $temporaire -Force
        $exe = Get-ChildItem -LiteralPath $temporaire -Filter 'Godot_v*_win64.exe' | Select-Object -First 1
        if (-not $exe) { throw 'Le fichier telecharge ne contient pas le moteur de jeu.' }
        if ((Get-AuthenticodeSignature -LiteralPath $exe.FullName).Status -eq 'HashMismatch') { throw 'Le fichier telecharge est abime. Relance Installer.bat.' }

        Move-Item -LiteralPath $exe.FullName -Destination $moteur -Force
        Remove-Item -LiteralPath $temporaire -Recurse -Force
    }

    Write-Host '  Copie du jeu...'
    foreach ($nom in 'lanceur.pck', 'icone.ico', 'installe.json') {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $nom) -Destination $dossier -Force
    }
    Expand-Archive -LiteralPath (Join-Path $PSScriptRoot 'jeu.zip') -DestinationPath $dossier -Force

    $bureau = [Environment]::GetFolderPath('Desktop')
    $raccourci = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $bureau 'Dernier Feu.lnk'))
    $raccourci.TargetPath = $moteur
    $raccourci.Arguments = '--main-pack "' + $lanceur + '"'
    $raccourci.WorkingDirectory = $dossier
    $raccourci.IconLocation = Join-Path $dossier 'icone.ico'
    $raccourci.Description = 'Dernier Feu'
    $raccourci.Save()

    Write-Host ''
    Write-Host '  C''est installe ! Utilise maintenant l''icone "Dernier Feu" sur ton bureau.'
    Start-Process -FilePath $moteur -ArgumentList ('--main-pack "' + $lanceur + '"') -WorkingDirectory $dossier
    Start-Sleep -Seconds 4
    exit 0
}
catch {
    Write-Host ''
    Write-Host ('  Probleme : ' + $_.Exception.Message) -ForegroundColor Yellow
    Write-Host ''
    exit 1
}
