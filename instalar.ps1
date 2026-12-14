# Instalador do Retorno Automático (versão completa) para Windows.
# Usa a ferramenta oficial do Google (adb) e instala pelo cabo USB. Não muda nada no computador além de uma pasta própria.
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Base = "https://github.com/diegoirs23/retorno-automatico-app/releases/latest/download"
$Dir = Join-Path $env:LOCALAPPDATA "RetornoAutomatico"
$Pkg = "app.retornoautomatico"
function Diga([string]$t, [string]$c = "Gray") { Write-Host $t -ForegroundColor $c }
function Falhou([string]$t) {
  Diga ""; Diga $t "Red"; Diga "Se precisar, chame o suporte no WhatsApp: (51) 98927-2716"
  Read-Host "Aperte Enter para fechar" | Out-Null; exit 1
}
New-Item -ItemType Directory -Force -Path $Dir | Out-Null
Set-Location $Dir
Diga ""; Diga "Instalador do Retorno Automático" "Green"; Diga ""

# 1. Ferramenta oficial do Google para falar com o celular pelo cabo.
$Adb = Join-Path $Dir "platform-toolsdb.exe"
if (-not (Test-Path $Adb)) {
  Diga "1/4  Baixando a ferramenta do Google (só na primeira vez)..."
  try { Invoke-WebRequest -UseBasicParsing "https://dl.google.com/android/repository/platform-tools-latest-windows.zip" -OutFile "pt.zip"
        Expand-Archive -Force "pt.zip" $Dir; Remove-Item "pt.zip" }
  catch { Falhou "Não consegui baixar a ferramenta do Google. Confira a internet." }
} else { Diga "1/4  Ferramenta do Google: ok" }

# 2. O aplicativo, conferido pela impressão digital publicada junto.
Diga "2/4  Baixando o Retorno Automático..."
try {
  Invoke-WebRequest -UseBasicParsing "$Base/version.json" -OutFile "version.json"
  $V = Get-Content -Raw "version.json" | ConvertFrom-Json
  Invoke-WebRequest -UseBasicParsing "$Base/RetornoAutomatico.apk" -OutFile "RetornoAutomatico.apk"
} catch { Falhou "Não consegui baixar o aplicativo. Confira a internet." }
if ((Get-FileHash "RetornoAutomatico.apk" -Algorithm SHA256).Hash.ToLower() -ne $V.sha256) { Falhou "O arquivo baixado não confere. Tente de novo." }
Diga "     Versão $($V.versionName) conferida."

# 3. Espera o celular aparecer e autorizar.
Diga "3/4  Agora o celular:"
Diga ""
Diga "     a) Ligue a Depuração USB no celular (o passo a passo está na página)." "White"
Diga "     b) Ligue o celular no computador com o cabo." "White"
Diga "     c) Se aparecer ""Permitir depuração USB?"" no celular, toque em Permitir." "White"
Diga ""
$ErrorActionPreference = "Continue"
& $Adb start-server 2>$null | Out-Null
$Serial = $null; $Ultimo = ""; $Inicio = Get-Date; $AvisoDriver = $false
while (-not $Serial) {
  $Lista = @(& $Adb devices 2>$null | Select-Object -Skip 1 | Where-Object { $_.Trim() -ne "" })
  $Prontos = @($Lista | Where-Object { $_ -match "	device$" })
  if ($Prontos.Count -gt 1) { $Estado = "varios" }
  elseif ($Prontos.Count -eq 1) { $Serial = ($Prontos[0] -split "	")[0]; break }
  elseif ($Lista -match "unauthorized") { $Estado = "autorizar" }
  else { $Estado = "nada" }
  if ($Estado -ne $Ultimo) {
    switch ($Estado) {
      "varios" { Diga "     Tem mais de um celular ligado. Deixe só o que vai receber o app." "Yellow" }
      "autorizar" { Diga "     Olhe o celular: toque em Permitir no aviso ""Permitir depuração USB?""." "Yellow" }
      "nada" { Diga "     Esperando o celular..." }
    }
    $Ultimo = $Estado
  }
  $Seg = ((Get-Date) - $Inicio).TotalSeconds
  if ($Estado -eq "nada" -and $Seg -gt 90 -and -not $AvisoDriver) {
    $AvisoDriver = $true
    Diga "     Ainda não apareceu. Confira: cabo que transfere dados (alguns só carregam) e Depuração USB ligada." "Yellow"
    Diga "     Samsung no Windows pode precisar do driver da Samsung: developer.samsung.com/android-usb-driver" "Yellow"
  }
  if ($Seg -gt 900) { Falhou "O celular não apareceu. Confira a Depuração USB e o cabo." }
  Start-Sleep -Seconds 2
}
$Modelo = (& $Adb -s $Serial shell getprop ro.product.model).Trim()
Diga "     Celular encontrado: $Modelo" "Green"

# 4. Instala, abre e desliga a Depuração USB.
Diga "4/4  Instalando..."
$Saida = (& $Adb -s $Serial install -r "RetornoAutomatico.apk" 2>&1 | Out-String)
if ($Saida -notmatch "Success") {
  if ($Saida -match "INSTALL_FAILED_USER_RESTRICTED|INSTALL_CANCELED_BY_USER") {
    Falhou "O celular não deixou instalar pelo cabo. Em Xiaomi, Redmi e Poco ligue também ""Instalar via USB"" nas Opções do desenvolvedor e rode de novo."
  }
  Falhou "Não consegui instalar: $($Saida.Trim())"
}
& $Adb -s $Serial shell am start -n "$Pkg/com.example.callresponder.MainActivity" 2>$null | Out-Null
& $Adb -s $Serial shell settings put global adb_enabled 0 2>$null | Out-Null
& $Adb kill-server 2>$null | Out-Null
Diga ""
Diga "Pronto! O Retorno Automático está instalado e aberto no celular." "Green"
Diga "Pode tirar o cabo. Desligamos a Depuração USB para você."
Diga "Agora é só seguir as telas do app no celular."
Diga ""
Read-Host "Aperte Enter para fechar" | Out-Null
