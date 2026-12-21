param([string]$Lune = "lune")
$ErrorActionPreference = "Stop"
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    & $Lune run Ferramentas/Gerar --check
    if ($LASTEXITCODE -ne 0) { throw "Verifique a sincronia entre os scripts e o jogo." }
    $tests = Get-ChildItem -LiteralPath Ferramentas -Filter "*.luau" | Where-Object BaseName -ne "Gerar" | Sort-Object Name
    foreach ($test in $tests) {
        Write-Output ("`n## " + $test.BaseName)
        & $Lune run ("Ferramentas/" + $test.BaseName)
        if ($LASTEXITCODE -ne 0) { throw "Falha em $($test.Name)" }
    }
    Write-Output ("Aprovação local em " + $tests.Count + " suítes.")
} finally {
    Pop-Location
}
