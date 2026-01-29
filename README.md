# Sistema de Cierre Diario Bancario (Core Simulado en COBOL)

Este proyecto simula un proceso **Batch de Cierre Diario** de una institución financiera. No es un simple CRUD; es una implementación de la lógica fundamental de actualización de saldos masiva, típica de entornos Mainframe (z/OS).

## Objetivo
Demostrar comprensión de:
1.  **Procesamiento Secuencial de Archivos (Balance Line Algorithm)**: Algoritmo clásico para cruce de maestro y novedades.
2.  **Manejo de Tipos de Datos Financieros**: Uso de `COMP-3` para precisión decimal.
3.  **Robustez y Tolerancia a Fallos**: Evitar ABENDs (cierres inesperados) mediante validación defensiva de datos (evitando errores S0C7).
4.  **Lógica de Negocio Bancaria**: Validación de fondos, bloqueos de cuenta y auditoría de rechazos.

## Estructura del Proyecto

```text
D:\CB\COBOL-CORE-BANCARIO
   ─src/
    ── BATCH01.cbl       # Programa principal (Source Code)
    copy/
    ── FD_MAESTRO.CPY    # Definición de Archivo Maestro
    ── FD_TRANSACCIONES.CPY # Definición de Transacciones
    ── FD_ERRORES.CPY    # Definición de Log de Errores
   ─data/
    ── MAESTRO.DAT       # (Input) Saldos al inicio del día
    ── TRANSACCIONES.DAT # (Input) Operaciones del día
    ── MAESTRO_ACTUALIZADO.DAT # (Output) Saldos finales
    ── ERRORES.LOG       # (Output) Rechazos y errores de datos

    run_batch.ps1         # Script de automatización (Windows)
```

## Lógica Implementada (Matching Logic)

El programa `BATCH01` lee secuencialmente el **Maestro de Clientes** y el **Archivo de Transacciones**. Ambos se asumen ordenados por `ID-CLIENTE`.

Se comparan las llaves:
1.  **Maestro = Transacción**: Se aplica la operación (Depósito/Retiro) en memoria. Se valida el estado de la cuenta y fondos. Se lee la siguiente transacción (puede haber múltiples transacciones por cliente).
2.  **Maestro < Transacción**: El cliente actual ya no tiene más movimientos. Se escribe su saldo final en el `MAESTRO_ACTUALIZADO` y se lee el siguiente Maestro.
3.  **Maestro > Transacción**: La transacción corresponde a un cliente que no existe en el maestro (Error de integridad). Se rechaza al Log de Errores.

### Validaciones de Negocio
*   **Fondos Insuficientes**: Si `Saldo < Retiro`, se rechaza la operación.
*   **Cuenta Bloqueada**: Si `Estado = 'B'`, se rechaza cualquier operación.
*   **Datos Corruptos**: Si el campo `MONTO` de la transacción no es numérico (basura), se captura el error antes de intentar el cálculo matemático, protegiendo el programa de caídas críticas.

## Cómo Ejecutar

### Requisitos
*   **GnuCOBOL**: Compilador Open Source compatible con COBOL 85/2002.
*   **Visual Studio Code**: Recomendado con la extensión "Bitlang.cobol" para resaltado de sintaxis.

### Pasos
1.  Abra una terminal de PowerShell en la carpeta del proyecto.
2.  Ejecute el script de automatización:
    ```powershell
    .\run_batch.ps1
    ```
    *Este script compila el código y ejecuta el binario resultante.*

### Archivos de Entrada (Ejemplo)

**MAESTRO.DAT**
```text
00001JUAN PEREZ          000001500000A  (Saldo: 1500.00, Activa)
00002MARIA GOMEZ         000000500000B  (Saldo: 500.00, Bloqueada)
```

**TRANSACCIONES.DAT**
```text
00001D000000500000 (Depósito 500.00 a Juan)
00001R000000200000 (Retiro 200.00 a Juan)
00002D000000100000 (Intento Depósito a Maria - Bloqueada)
```

## Salida Esperada

El sistema generará `MAESTRO_ACTUALIZADO.DAT` con los nuevos saldos y `ERRORES.LOG` con las operaciones rechazadas.