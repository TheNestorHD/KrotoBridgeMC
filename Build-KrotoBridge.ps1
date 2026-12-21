param([switch]$SkipJavaInstall)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$GradleVersion = '8.14.3'
$ToolsRoot = Join-Path $env:LOCALAPPDATA 'KrotoBridge\tools'
$GradleHome = Join-Path $ToolsRoot "gradle-$GradleVersion"
$GradleZip = Join-Path $ToolsRoot "gradle-$GradleVersion-bin.zip"
$DistDir = Join-Path $ProjectRoot 'dist'

try {
    Write-Host 'KrotoBridge - instalador de herramientas y compilador' -ForegroundColor Green
    if (-not (Test-Path (Join-Path $ProjectRoot 'build.gradle'))) { throw 'No encuentro build.gradle. Extrae el repositorio completo y ejecuta este script desde su carpeta.' }

    Write-Host "`n[1/4] Comprobando Java 21" -ForegroundColor Cyan
    $javaCommand = Get-Command java -ErrorAction SilentlyContinue
    $javaOk = $false
    if ($javaCommand) {
        $javaVersionOutput = (& java -version 2>&1 | Out-String)
        if ($javaVersionOutput -match 'version "21([.+-]|")') { $javaOk = $true }
        else { Write-Host $javaVersionOutput }
    }

    if (-not $javaOk) {
        if ($SkipJavaInstall) { throw 'Java 21 no está disponible y se indicó -SkipJavaInstall.' }
        $winget = Get-Command winget -ErrorAction SilentlyContinue
        if (-not $winget) { throw 'No se encontró Java 21 ni winget. Instala Eclipse Temurin JDK 21 desde https://adoptium.net/temurin/releases/?version=21 y vuelve a ejecutar.' }
        Write-Host 'Instalando Eclipse Temurin JDK 21 mediante winget...'
        & winget install --id EclipseAdoptium.Temurin.21.JDK --exact --silent --accept-package-agreements --accept-source-agreements
        if ($LASTEXITCODE -ne 0) { throw "winget terminó con código $LASTEXITCODE. Instala Java 21 manualmente." }
        $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
        if (-not (Get-Command java -ErrorAction SilentlyContinue)) { throw 'Java se instaló, pero esta terminal no lo encuentra. Cierra la ventana, abre otra y vuelve a ejecutar.' }
        $javaVersionOutput = (& java -version 2>&1 | Out-String)
        if ($javaVersionOutput -notmatch 'version "21([.+-]|")') { throw "La versión de Java encontrada no es 21: $javaVersionOutput" }
    }

    Write-Host "`n[2/4] Preparando Gradle $GradleVersion" -ForegroundColor Cyan
    New-Item -ItemType Directory -Force -Path $ToolsRoot | Out-Null
    $GradleExecutable = Join-Path $GradleHome 'bin\gradle.bat'
    if (-not (Test-Path $GradleExecutable)) {
        if (-not (Test-Path $GradleZip)) {
            $downloadUrl = "https://services.gradle.org/distributions/gradle-$GradleVersion-bin.zip"
            Write-Host "Descargando $downloadUrl"
            Invoke-WebRequest -Uri $downloadUrl -OutFile $GradleZip
        }
        Expand-Archive -LiteralPath $GradleZip -DestinationPath $ToolsRoot -Force
    }
    if (-not (Test-Path $GradleExecutable)) { throw "No se encontró $GradleExecutable" }

    Write-Host "`n[3/4] Compilando KrotoBridge" -ForegroundColor Cyan
    Push-Location $ProjectRoot
    try {
        & $GradleExecutable clean build --no-daemon
        if ($LASTEXITCODE -ne 0) { throw "Gradle falló con código $LASTEXITCODE." }
    } finally { Pop-Location }

    Write-Host "`n[4/4] Preparando el JAR" -ForegroundColor Cyan
    $jarFiles = @(Get-ChildItem (Join-Path $ProjectRoot 'build\libs') -Filter '*.jar' -File | Where-Object { $_.Name -notlike '*-sources.jar' -and $_.Name -notlike '*-javadoc.jar' })
    if ($jarFiles.Count -ne 1) { throw "Se esperaba un único JAR instalable y se encontraron $($jarFiles.Count). Revisa build\libs." }
    New-Item -ItemType Directory -Force -Path $DistDir | Out-Null
    $finalJar = Join-Path $DistDir $jarFiles[0].Name
    Copy-Item -LiteralPath $jarFiles[0].FullName -Destination $finalJar -Force
    Write-Host "`nCOMPILACIÓN CORRECTA" -ForegroundColor Green
    Write-Host "JAR listo: $finalJar" -ForegroundColor Green
    Write-Host 'Sube ese archivo a la carpeta mods del servidor NeoForge 1.21.1.'
    Write-Host 'No subas los archivos -sources.jar ni la carpeta build completa.'
} catch {
    Write-Host "`nERROR: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
