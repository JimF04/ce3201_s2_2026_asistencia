# CE3201 | Taller de Diseño Digital
# Sprint 0 - User Story 2.3: Flujo de automatizacion local (PowerShell)
# Uso:
#   .\run_sim.ps1                      -> behavioral, compila + simula + parsea
#   .\run_sim.ps1 -Model structural    -> structural, compila + simula + parsea
#   .\run_sim.ps1 -Target compile      -> solo compilacion
#   .\run_sim.ps1 -Target sim          -> solo simulacion
#   .\run_sim.ps1 -Target parse        -> solo parseo del log
#   .\run_sim.ps1 -Target clean        -> elimina artefactos generados
#   .\run_sim.ps1 -Target fix          -> compila solo el behavioral y re-lanza vsim
#                                         (util cuando el .do de Quartus ya corrio
#                                          y fallo por no encontrar parity_checker_behavioral)

param(
    [string]$Target = "all",
    [ValidateSet("behavioral", "structural")]
    [string]$Model = "behavioral"
)

# ---------------------------------------------------------------------------
# Rutas
# ---------------------------------------------------------------------------
$RTL_DIR    = "..\rtl"
$SCRIPTS    = "..\scripts"
$WORK_LIB   = "work"
$TRANSCRIPT = "questa_transcript.log"
$SUMMARY    = "questa_test_summary.log"

$SRC_STRUCTURAL = "$RTL_DIR\parity_checker_structural.sv"
$SRC_BEHAVIORAL = "$RTL_DIR\parity_checker_behavioral.sv"
$SRC_TOP        = "$RTL_DIR\parity_checker_top.sv"
$SRC_TB         = "tb_parity_checker.sv"

# Define a pasar a vlog segun el modelo seleccionado
$DEFINE = if ($Model -eq "structural") { "+define+STRUCTURAL" } else { "" }

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
function Write-Step { param([string]$msg) Write-Host "[SIM] $msg" -ForegroundColor Cyan }
function Write-Ok   { param([string]$msg) Write-Host "[OK]  $msg" -ForegroundColor Green }
function Write-Fail { param([string]$msg) Write-Host "[ERR] $msg" -ForegroundColor Red }

function Assert-Command {
    param([string]$cmd)
    if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) {
        Write-Fail "'$cmd' no encontrado en PATH. Verifique la instalacion de ModelSim/Questa."
        exit 1
    }
}

# ---------------------------------------------------------------------------
# Targets
# ---------------------------------------------------------------------------
function Invoke-Compile {
    Write-Step "Compilando modelo: $Model"
    Assert-Command "vlib"
    Assert-Command "vlog"

    if (Test-Path $WORK_LIB) {
        & vdel -lib $WORK_LIB -all
    }
    & vlib $WORK_LIB
    if ($LASTEXITCODE -ne 0) { Write-Fail "vlib fallo"; exit 1 }

    & vmap work $WORK_LIB
    if ($LASTEXITCODE -ne 0) { Write-Fail "vmap fallo"; exit 1 }

    # Siempre compilar ambos modulos RTL (el top los referencia aunque el ifdef descarte uno)
    & vlog -sv -work $WORK_LIB $DEFINE $SRC_STRUCTURAL
    if ($LASTEXITCODE -ne 0) { Write-Fail "Compilacion de structural fallo"; exit 1 }

    & vlog -sv -work $WORK_LIB $DEFINE $SRC_BEHAVIORAL
    if ($LASTEXITCODE -ne 0) { Write-Fail "Compilacion de behavioral fallo"; exit 1 }

    & vlog -sv -work $WORK_LIB $DEFINE $SRC_TOP
    if ($LASTEXITCODE -ne 0) { Write-Fail "Compilacion de top fallo"; exit 1 }

    & vlog -sv -work $WORK_LIB $DEFINE $SRC_TB
    if ($LASTEXITCODE -ne 0) { Write-Fail "Compilacion del testbench fallo"; exit 1 }

    Write-Ok "Compilacion exitosa."
}

function Invoke-Sim {
    Write-Step "Ejecutando simulacion (modelo: $Model)..."
    Assert-Command "vsim"

    & vsim -c -do "log -r /*; run -all; quit -f" -l $TRANSCRIPT work.tb_parity_checker
    if ($LASTEXITCODE -ne 0) { Write-Fail "Simulacion fallo"; exit 1 }

    Write-Ok "Simulacion completada. Transcript: $TRANSCRIPT"
}

function Invoke-Parse {
    Write-Step "Ejecutando parser de logs..."
    Assert-Command "python"

    & python "$SCRIPTS\parse_logs.py" $TRANSCRIPT $SUMMARY
    $code = $LASTEXITCODE

    if ($code -eq 0) {
        Write-Ok "Summary generado: $SUMMARY"
    } else {
        Write-Fail "El parser reporta fallos. Revise: $SUMMARY"
        exit 1
    }
}

function Invoke-Clean {
    Write-Step "Limpiando artefactos..."
    $targets = @($WORK_LIB, $TRANSCRIPT, $SUMMARY, "transcript", "modelsim.ini")
    foreach ($t in $targets) {
        if (Test-Path $t) {
            Remove-Item -Recurse -Force $t
            Write-Host "  Eliminado: $t"
        }
    }
    Write-Ok "Limpieza completa."
}

# Compila solo el behavioral y re-lanza vsim.
# Util cuando el .do de Quartus ya corrio, compilo structural y top,
# pero fallo en vsim por no encontrar parity_checker_behavioral.
function Invoke-Fix {
    Write-Step "Compilando behavioral faltante y re-lanzando vsim..."
    Assert-Command "vlog"
    Assert-Command "vsim"

    & vlog -sv -work work $SRC_BEHAVIORAL
    if ($LASTEXITCODE -ne 0) { Write-Fail "Compilacion de behavioral fallo"; exit 1 }
    Write-Ok "parity_checker_behavioral compilado."

    & vsim -c -do "log -r /*; run -all; quit -f" -l $TRANSCRIPT `
        -L altera_ver -L lpm_ver -L sgate_ver -L altera_mf_ver `
        -L altera_lnsim_ver -L cyclonev_ver -L cyclonev_hssi_ver `
        -L cyclonev_pcie_hip_ver -L rtl_work -L work `
        -voptargs="+acc" work.tb_parity_checker
    if ($LASTEXITCODE -ne 0) { Write-Fail "Simulacion fallo"; exit 1 }

    Write-Ok "Simulacion completada. Transcript: $TRANSCRIPT"
}

# ---------------------------------------------------------------------------
# Dispatch
# ---------------------------------------------------------------------------
switch ($Target) {
    "compile" { Invoke-Compile }
    "sim"     { Invoke-Sim }
    "parse"   { Invoke-Parse }
    "clean"   { Invoke-Clean }
    "fix"     { Invoke-Fix }
    "all"     { Invoke-Compile; Invoke-Sim; Invoke-Parse }
    default   {
        Write-Fail "Target desconocido: '$Target'"
        Write-Host "Uso: .\run_sim.ps1 [-Model behavioral|structural] [-Target all|compile|sim|parse|fix|clean]"
        exit 1
    }
}