$ErrorActionPreference = "Stop"

Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "  SISTEMA DE CIERRE DIARIO BANCARIO (COBOL)   " -ForegroundColor Cyan
Write-Host "==============================================" -ForegroundColor Cyan

# Check for GnuCOBOL
if (Get-Command "cobc" -ErrorAction SilentlyContinue) {
    Write-Host "[INFO] GnuCOBOL compiler found." -ForegroundColor Green
    
    # Create bin directory if not exists
    if (!(Test-Path "bin")) { mkdir bin | Out-Null }

    # Compile
    Write-Host "[INFO] Compiling src/BATCH01.cbl..."
    cobc -x -I copy -o bin/BATCH01.exe src/BATCH01.cbl
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "[SUCCESS] Compilation successful." -ForegroundColor Green
        
        # Run
        Write-Host "[INFO] Running Batch Process..." -ForegroundColor Yellow
        Start-Process -FilePath "bin\BATCH01.exe" -Wait -NoNewWindow
        
        Write-Host "`n[RESULTS]" -ForegroundColor Cyan
        Write-Host "----------------------------------------------"
        
        if (Test-Path "data/MAESTRO_ACTUALIZADO.DAT") {
            Write-Host "CONTENIDO DE MAESTRO_ACTUALIZADO.DAT:" -ForegroundColor White
            Get-Content "data/MAESTRO_ACTUALIZADO.DAT"
        }
        
        if (Test-Path "data/ERRORES.LOG") {
            Write-Host "`nCONTENIDO DE ERRORES.LOG:" -ForegroundColor Red
            Get-Content "data/ERRORES.LOG"
        }

    } else {
        Write-Host "[ERROR] Compilation failed." -ForegroundColor Red
    }
} else {
    Write-Host "[WARNING] GnuCOBOL (cobc) not found in PATH." -ForegroundColor Yellow
    Write-Host "To run this project, please install GnuCOBOL."
    Write-Host "You can inspect the code in 'src/BATCH01.cbl' and data in 'data/'."
}
