       FD  MAESTRO-FILE
           LABEL RECORD STANDARD.
       01  REG-MAESTRO.
           05  MST-ID                PIC 9(05).
           05  MST-NOMBRE            PIC X(20).
           05  MST-SALDO             PIC 9(10)V99.
           05  MST-ESTADO            PIC X(01).
               88 MST-ACTIVA         VALUE 'A'.
               88 MST-BLOQUEADA      VALUE 'B'.
