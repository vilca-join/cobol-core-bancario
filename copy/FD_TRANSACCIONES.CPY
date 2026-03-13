       FD  TRANS-FILE
           LABEL RECORD STANDARD.
       01  REG-TRANSACCION.
           05  TX-ID-RAW             PIC 9(05).
           05  TX-TIPO-OP            PIC X(01).
               88 TX-DEPOSITO        VALUE 'D'.
               88 TX-RETIRO          VALUE 'R'.
           05  TX-MONTO-RAW          PIC 9(10)V99.
