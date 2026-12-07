# Blatant Client updater: run by the launcher before each start.
# Brings mods, the Blatant list, capes and the loading screen in line with the GitHub repo.
# Never blocks the launch: on any failure the current files are kept untouched.
param(
    [string]$Mc = $env:INST_MC_DIR,
    [string]$Base = 'https://raw.githubusercontent.com/SheeroETH/blatant-client/main'
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    if (-not $Mc) { $Mc = Join-Path $PSScriptRoot '.minecraft' }
    $manifest = (Invoke-WebRequest "$Base/manifest.json" -UseBasicParsing -TimeoutSec 10).Content | ConvertFrom-Json

    # phase 1: download everything that differs into temp files; nothing in the game folder changes yet
    $wanted = @{}
    $pending = @()
    foreach ($p in $manifest.files.PSObject.Properties) {
        $rel = $p.Name
        # the manifest comes from the network: only plain paths inside the four synced folders are accepted
        if ($rel -notmatch '^(mods|config|resources|CustomSkinLoader)/[^:\x5c]+$' -or $rel -match '\.\.') { throw "bad path $rel" }
        $wanted[$rel] = $true
        $dest = Join-Path $Mc $rel
        if ((Test-Path -LiteralPath $dest) -and (Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash -eq $p.Value) { continue }
        $url = "$Base/files/" + ((($rel -split '/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/')
        $tmp = [IO.Path]::GetTempFileName()
        Invoke-WebRequest $url -OutFile $tmp -UseBasicParsing -TimeoutSec 180
        if ((Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash -ne $p.Value) { throw "bad hash $rel" }
        $pending += , @($tmp, $dest)
    }

    # phase 2: all downloads are verified, apply them and drop mods that left the pack (two versions of a mod crash the game)
    foreach ($f in $pending) {
        [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($f[1])) | Out-Null
        [IO.File]::Copy($f[0], $f[1], $true)
        [IO.File]::Delete($f[0])
    }
    Get-ChildItem -LiteralPath (Join-Path $Mc 'mods') -Filter *.jar |
        Where-Object { $_.Name -notlike '*OptiFine*' -and -not $wanted["mods/$($_.Name)"] } |
        ForEach-Object { [IO.File]::Delete($_.FullName) }
    Write-Host "Blatant Client a jour ($($pending.Count) fichier(s) mis a jour)."
} catch {
    Write-Host "Mise a jour Blatant ignoree : $_"
}
exit 0
