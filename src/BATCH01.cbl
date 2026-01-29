
       IDENTIFICATION DIVISION.
       PROGRAM-ID. BATCH01.
       AUTHOR. JOSE-VILCA-DEV.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT MAESTRO-FILE ASSIGN TO "data/MAESTRO.DAT"
               ORGANIZATION IS LINE SEQUENTIAL.
           
           SELECT NEW-MAESTRO-FILE 
           ASSIGN TO "data/MAESTRO_ACTUALIZADO.DAT"
               ORGANIZATION IS LINE SEQUENTIAL.

           SELECT TRANS-FILE ASSIGN TO "data/TRANSACCIONES.DAT"
               ORGANIZATION IS LINE SEQUENTIAL.

           SELECT ERROR-FILE ASSIGN TO "data/ERRORES.LOG"
               ORGANIZATION IS LINE SEQUENTIAL.

       DATA DIVISION.
       FILE SECTION.
       
       FD  MAESTRO-FILE.
       01  REG-MAESTRO.
           05  MST-ID                PIC 9(05).
           05  MST-NOMBRE            PIC X(20).
           05  MST-SALDO             PIC 9(10)V99.
           05  MST-ESTADO            PIC X(01).
               88 MST-ACTIVA         VALUE 'A'.
               88 MST-BLOQUEADA       VALUE 'B'.

       FD  NEW-MAESTRO-FILE.
       01  REG-NEW-MAESTRO.
           05  NEW-MST-ID            PIC 9(05).
           05  NEW-MST-NOMBRE        PIC X(20).
           05  NEW-MST-SALDO         PIC 9(10)V99.
           05  NEW-MST-ESTADO        PIC X(01).

       FD  TRANS-FILE.
       01  REG-TRANSACCION.
           05  TX-ID-RAW             PIC 9(05).
           05  TX-TIPO-OP            PIC X(01).
               88 TX-DEPOSITO        VALUE 'D'.
               88 TX-RETIRO          VALUE 'R'.
           05  TX-MONTO-RAW          PIC 9(10)V99.

       FD  ERROR-FILE.       
       01  REG-ERROR             PIC X(61).
       

       WORKING-STORAGE SECTION.
       01  WS-FLAGS.
           05  WS-EOF-MST            PIC X VALUE 'N'.
           05  WS-EOF-TX             PIC X VALUE 'N'.
       
       01  WS-KEYS.
           05  WS-MST-KEY            PIC 9(05).
           05  WS-TX-KEY             PIC 9(05).
       
       01  WS-CALCS.
           05  WS-MONTO-DEC          PIC 9(10)V99 COMP-3.
           05  WS-SALDO-TEMP         PIC S9(10)V99 COMP-3.
       
       01  WS-COUNTERS.
           05  CNT-READ-MST          PIC 9(05) VALUE 0.
           05  CNT-READ-TX           PIC 9(05) VALUE 0.
           05  CNT-ERRORS            PIC 9(05) VALUE 0.
           05  CNT-UPDATES           PIC 9(05) VALUE 0.
           05  CNT-WRITTEN           PIC 9(05) VALUE 0.

       01  WS-ERROR-RECORD.
           05  WSE-ID            PIC 9(05).
           05  FILLER            PIC X(03) VALUE " | ".
           05  WSE-MENSAJE       PIC X(40).
           05  FILLER            PIC X(03) VALUE " | ".
           05  WSE-FECHA         PIC X(08).

       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 1000-INICIO.
           PERFORM 2000-PROCESO UNTIL WS-MST-KEY = 99999 
                                AND WS-TX-KEY = 99999.
           PERFORM 3000-FINAL.
           STOP RUN.

       1000-INICIO.
           OPEN INPUT  MAESTRO-FILE
                       TRANS-FILE.
           OPEN OUTPUT NEW-MAESTRO-FILE
                       ERROR-FILE.
           
           DISPLAY "INICIANDO PROCESO BATCH DE CIERRE DIARIO...".
           
           PERFORM 8000-READ-MAESTRO.
           PERFORM 8100-READ-TRANS.

       2000-PROCESO.
           IF WS-MST-KEY < WS-TX-KEY
               PERFORM 2100-ESCRIBIR-MAESTRO
               PERFORM 8000-READ-MAESTRO
           ELSE
               IF WS-MST-KEY = WS-TX-KEY
                   PERFORM 2200-APLICAR-TRANSACCION
                   PERFORM 8100-READ-TRANS
               ELSE
                   PERFORM 2300-ERROR-CLIENTE-NO-EXISTE
                   PERFORM 8100-READ-TRANS
               END-IF
           END-IF.

       2100-ESCRIBIR-MAESTRO.
           MOVE MST-ID     TO NEW-MST-ID.
           MOVE MST-NOMBRE TO NEW-MST-NOMBRE.
           MOVE MST-SALDO  TO NEW-MST-SALDO.
           MOVE MST-ESTADO TO NEW-MST-ESTADO.
           WRITE REG-NEW-MAESTRO.
           ADD 1 TO CNT-WRITTEN.

       2200-APLICAR-TRANSACCION.
           IF MST-BLOQUEADA
               PERFORM 9000-LOG-ERROR-BLOQUEO
               EXIT PARAGRAPH
           END-IF.

           IF TX-MONTO-RAW IS NOT NUMERIC
               PERFORM 9100-LOG-ERROR-DATO-INVALIDO
               EXIT PARAGRAPH
           END-IF.

           MOVE TX-MONTO-RAW TO WS-MONTO-DEC.
           MOVE MST-SALDO    TO WS-SALDO-TEMP.

           IF TX-DEPOSITO
               ADD WS-MONTO-DEC TO WS-SALDO-TEMP
               ADD 1 TO CNT-UPDATES
           ELSE
               IF TX-RETIRO
                   IF WS-SALDO-TEMP >= WS-MONTO-DEC
                       SUBTRACT WS-MONTO-DEC FROM WS-SALDO-TEMP
                       ADD 1 TO CNT-UPDATES
                   ELSE
                       PERFORM 9200-LOG-ERROR-FONDOS
                       EXIT PARAGRAPH
                   END-IF
               ELSE
                   PERFORM 9300-LOG-ERROR-TIPO-OP
                   EXIT PARAGRAPH
               END-IF
           END-IF.

           MOVE WS-SALDO-TEMP TO MST-SALDO.      

       3000-FINAL.
           CLOSE MAESTRO-FILE TRANS-FILE NEW-MAESTRO-FILE ERROR-FILE.
           
           DISPLAY "----------------------------------------".
           DISPLAY "PROCESO COMPLETADO.".
           DISPLAY "MAESTROS LEIDOS   : " CNT-READ-MST.
           DISPLAY "TRANSACC LEIDAS   : " CNT-READ-TX.
           DISPLAY "ACTUALIZACIONES   : " CNT-UPDATES.
           DISPLAY "ERRORES           : " CNT-ERRORS.
           DISPLAY "NUEVO MAESTRO GEN : " CNT-WRITTEN.
           DISPLAY "----------------------------------------".

       8000-READ-MAESTRO.
           READ MAESTRO-FILE
               AT END
                   MOVE 99999 TO WS-MST-KEY
                   MOVE 'Y' TO WS-EOF-MST
               NOT AT END
                   ADD 1 TO CNT-READ-MST
                   MOVE MST-ID TO WS-MST-KEY
           END-READ.

       8100-READ-TRANS.
           READ TRANS-FILE
               AT END
                   MOVE 99999 TO WS-TX-KEY
                   MOVE 'Y' TO WS-EOF-TX
               NOT AT END
                   ADD 1 TO CNT-READ-TX
                   IF TX-ID-RAW IS NUMERIC
                       MOVE TX-ID-RAW TO WS-TX-KEY
                   ELSE
                       PERFORM 9100-LOG-ERROR-DATO-INVALIDO
                       PERFORM 8100-READ-TRANS
                   END-IF
           END-READ.

       9000-LOG-ERROR-BLOQUEO.
           INITIALIZE WS-ERROR-RECORD.
           MOVE MST-ID TO WSE-ID.
           MOVE "CUENTA BLOQUEADA" TO WSE-MENSAJE.
           MOVE FUNCTION CURRENT-DATE(1:8) TO WSE-FECHA.
           
           WRITE REG-ERROR FROM WS-ERROR-RECORD.
           ADD 1 TO CNT-ERRORS.

       2300-ERROR-CLIENTE-NO-EXISTE.
           INITIALIZE WS-ERROR-RECORD
           MOVE TX-ID-RAW TO WSE-ID
           MOVE "CLIENTE NO ENCONTRADO EN MAESTRO" TO WSE-MENSAJE
           MOVE FUNCTION CURRENT-DATE(1:8) TO WSE-FECHA
           WRITE REG-ERROR FROM WS-ERROR-RECORD
           ADD 1 TO CNT-ERRORS.

       9100-LOG-ERROR-DATO-INVALIDO.
           INITIALIZE WS-ERROR-RECORD
           MOVE TX-ID-RAW TO WSE-ID
           MOVE "FORMATO INVALIDO EN TRANSACCION" TO WSE-MENSAJE
           MOVE FUNCTION CURRENT-DATE(1:8) TO WSE-FECHA
           WRITE REG-ERROR FROM WS-ERROR-RECORD
           ADD 1 TO CNT-ERRORS.

       9200-LOG-ERROR-FONDOS.
           INITIALIZE WS-ERROR-RECORD
           MOVE MST-ID TO WSE-ID
           MOVE "FONDOS INSUFICIENTES" TO WSE-MENSAJE
           MOVE FUNCTION CURRENT-DATE(1:8) TO WSE-FECHA
           WRITE REG-ERROR FROM WS-ERROR-RECORD
           ADD 1 TO CNT-ERRORS.

       9300-LOG-ERROR-TIPO-OP.
           INITIALIZE WS-ERROR-RECORD
           MOVE MST-ID TO WSE-ID
           MOVE "TIPO OPERACION INVALIDA" TO WSE-MENSAJE
           MOVE FUNCTION CURRENT-DATE(1:8) TO WSE-FECHA
           WRITE REG-ERROR FROM WS-ERROR-RECORD
           ADD 1 TO CNT-ERRORS.