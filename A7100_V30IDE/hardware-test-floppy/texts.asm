; ---------------------------------------------------------------------------------------------------------------------
; Table of the tests: number, flags, routine, name (at most 31 characters), answer to the question for a test plug (0 not
; asked, 1 no, 2 yes). The order is the one of "all tests"
; ---------------------------------------------------------------------------------------------------------------------
TESTSIZE    =   8
        .even
tests:
        .byte   0x00,AUTO+CLOCK
        .word   t_databus,n_databus,0
        .byte   0x01,AUTO+CLOCK
        .word   t_addrbus,n_addrbus,0
        .byte   0x02,AUTO+CLOCK
        .word   t_marchhigh,n_marchhigh,0
        .byte   0x03,AUTO+CLOCK
        .word   t_marchlow,n_marchlow,0
        .byte   0x04,AUTO
        .word   t_keephigh,n_keephigh,0
        .byte   0x05,AUTO
        .word   t_keeplow,n_keeplow,0
        .byte   0x06,AUTO+CLOCK
        .word   t_opsparity,n_ops,0
        .byte   0x07,AUTO+CLOCK
        .word   t_zpsparity,n_zps,0
        .byte   0x08,AUTO+CLOCK
        .word   t_byteword,n_byteword,0
        .byte   0x09,AUTO+CLOCK
        .word   t_cpu,n_cpu,0
        .byte   0x30,AUTO+CLOCK
        .word   t_v30,n_v30,0
        .byte   0x31,AUTO
        .word   t_clock,n_clock,0
        .byte   0x0a,AUTO+CLOCK
        .word   t_timer,n_timer,0
        .byte   0x0b,AUTO+CLOCK
        .word   t_pic,n_pic,0
        .byte   0x0c,AUTO+CLOCK
        .word   t_softint,n_softint,0
        .byte   0x0d,AUTO+CLOCK
        .word   t_rom,n_rom,0
        .byte   0x0e,AUTO+CLOCK
        .word   t_timeout,n_timeout,0
        .byte   0x0f,AUTO+CLOCK
        .word   t_ppi,n_ppi,0
        .byte   0x12,AUTO+CLOCK
        .word   t_usart,n_usart,0
        .byte   0x32,AUTO+CLOCK
        .word   t_chips,n_chips,0
        .byte   0x33,AUTO+CLOCK
        .word   t_blocks,n_blocks,0
        .byte   0x16,AUTO+CLOCK
        .word   t_8087,n_8087,0
        .byte   0x1a,AUTO+CLOCK
        .word   t_aspctc,n_aspctc,0
        .byte   0x1b,AUTO+CLOCK+PLUG
        .word   t_aspsio,n_aspsio,0
        .byte   0x1c,AUTO+CLOCK+PLUG
        .word   t_asppio,n_asppio,0
        .byte   0x1d,AUTO+CLOCK
        .word   t_term,n_term,0
        .byte   0x1e,AUTO+CLOCK
        .word   t_kes,n_kes,0
        .byte   0x14,AUTO
        .word   t_fdread,n_fdread,0
        .byte   0x34,AUTO
        .word   t_ide,n_ide,0
        .byte   0x13,PLUG+CLOCK
        .word   t_printer,n_printer,0
        .byte   0x15,0
        .word   t_fdwrite,n_fdwrite,0
        .byte   0x21,0
        .word   t_screen,n_screen,0
        .byte   0x22,0
        .word   t_keyboard,n_keyboard,0
testsend:
NTESTS      =   (testsend-tests)/TESTSIZE

n_databus:  .asciz  "DATA BUS"
n_addrbus:  .asciz  "ADDRESS BUS"
n_marchhigh: .asciz "MEMORY FROM 20000"
n_marchlow: .asciz  "MEMORY BELOW 20000"
n_keephigh: .asciz  "MEMORY KEEPS DATA FROM 20000"
n_keeplow:  .asciz  "MEMORY KEEPS DATA BELOW 20000"
n_ops:      .asciz  "PARITY LOGIC OF THE OPS"
n_zps:      .asciz  "PARITY LOGIC OF THE ZPS"
n_byteword: .asciz  "BYTE AND WORD ACCESSES"
n_cpu:      .asciz  "CPU INSTRUCTIONS"
n_timer:    .asciz  "TIMER 8253"
n_pic:      .asciz  "INTERRUPT CONTROLLER 8259"
n_softint:  .asciz  "SOFTWARE INTERRUPTS, TRAPS"
n_rom:      .asciz  "ROM CHECKSUM"
n_timeout:  .asciz  "BUS TIME-OUT"
n_ppi:      .asciz  "PARALLEL INTERFACE 8255"
n_usart:    .asciz  "KEYBOARD INTERFACE 8251"
n_printer:  .asciz  "PRINTER INTERFACE WITH PLUG"
n_fdread:   .asciz  "READ FLOPPIES"
n_fdwrite:  .asciz  "WRITE TO A FLOPPY"
n_8087:     .asciz  "ARITHMETIC PROCESSOR 8087"
n_aspctc:   .asciz  "ASP COUNTERS"
n_aspsio:   .asciz  "ASP SERIAL INTERFACES"
n_asppio:   .asciz  "ASP PARALLEL INTERFACE"
n_term:     .asciz  "TERMINAL CARD ABS, KGS"
n_kes:      .asciz  "DISK CONTROLLER KES"
n_screen:   .asciz  "SCREEN"
n_keyboard: .asciz  "KEYBOARD"
n_v30:      .asciz  "V30 INSTRUCTIONS"
n_clock:    .asciz  "CLOCK SWITCH"
n_chips:    .asciz  "CHIP REGISTERS, 20000 TIMES"
n_blocks:   .asciz  "BLOCK MOVES"
n_ide:      .asciz  "IDE DEVICES"

; ---------------------------------------------------------------------------------------------------------------------
; Texts. 10 = new line
; ---------------------------------------------------------------------------------------------------------------------
txt_title:
        .byte   10,10
        .ascii  "HARDWARE TEST A7100 AND A7100_V30IDE, V1.0, 2026-12-25"
        .byte   10,10,0
txt_cpu:
        .asciz  "CPU:    "
txt_8086:
        .asciz  "8086, "
txt_v30:
        .asciz  "V30, "
txt_and:
        .asciz  " AND "
txt_mhz:
        .asciz  " MHZ"
txt_87:
        .asciz  ", 8087"
txt_no87:
        .asciz  ", NO 8087"
txt_memory:
        .byte   10
        .asciz  "MEMORY: "
txt_kbyte:
        .asciz  " KBYTE"
txt_zps:
        .asciz  ", ZPS"
txt_ops:
        .asciz  ", OPS WITH THE PARITY PORTS"
txt_noparity:
        .asciz  " WITHOUT PARITY"
txt_cards:
        .byte   10
        .asciz  "FOUND: "
txt_term:
        .asciz  " ABS OR KGS "
txt_kes:
        .asciz  " KES "
txt_asp:
        .asciz  " ASP "
txt_ide:
        .asciz  " IDE INTERFACE "
txt_help:
        .byte   10
        .ascii  "T        ALL TESTS         T 02 0A  THESE TESTS       L  LIST OF THE TESTS"
        .byte   10
        .ascii  "R        ALL, REPEATED     R 02 0A  THESE, REPEATED   S  SUMMARY"
        .byte   10
        .ascii  "C S/F/B  CLOCK SLOW, FAST, BOTH     H  STOP AFTER AN ERROR ON/OFF"
        .byte   10
        .ascii  "I        CONFIGURATION     ?  THIS HELP      E  END, BACK TO THE MONITOR"
        .byte   10
        .ascii  "ANY KEY STOPS AFTER THE PRESENT TEST"
        .byte   10,0
txt_prompt:
        .asciz  "TEST>"
txt_unknown:
        .byte   10
        .asciz  "UNKNOWN COMMAND, ? SHOWS THE HELP"
txt_halt0:
        .asciz  "NO STOP AFTER ERRORS"
txt_halt1:
        .asciz  "STOP AFTER AN ERROR"
txt_clocks:
        .asciz  "CLOCK: "
txt_slowonly:
        .asciz  "SLOW"
txt_fastonly:
        .asciz  "FAST"
txt_both:
        .asciz  "BOTH, ONE AFTER THE OTHER"
txt_noclock:
        .byte   10
        .asciz  "THIS COMPUTER HAS NO CLOCK SWITCH"
txt_star:
        .asciz  "* = ONLY IF SELECTED BY ITS NUMBER"
txt_sumhead:
        .asciz  "TEST                                RUNS   FAILED   ERRORS"
txt_notest:
        .byte   10
        .asciz  "THERE IS NO SUCH TEST, L SHOWS THE LIST"
txt_stopped:
        .asciz  "STOPPED. "
txt_passes:
        .asciz  "PASSES: "
txt_runs:
        .asciz  "  TESTS: "
txt_failed:
        .asciz  "  FAILED: "
txt_skipped:
        .asciz  "  SKIPPED: "
txt_failedtests:
        .byte   10
        .asciz  "TESTS WITH ERRORS SINCE THE START:"
txt_more:
        .asciz  "    PRESS A KEY TO GO ON"
txt_plug:
        .asciz  "TEST PLUG FITTED (Y/N)? "
txt_slow:
        .asciz  "SLOW"
txt_fast:
        .asciz  "FAST"
txt_skip:
        .asciz  "SKIPPED"
txt_passed:
        .asciz  "PASSED"
txt_fail:
        .asciz  "FAILED ("
txt_go:
        .asciz  "    PRESS A KEY TO GO ON, ESC TO STOP"
txt_err:
        .asciz  "    "
txt_expected:
        .asciz  ", EXPECTED "
txt_read:
        .asciz  ", READ "
txt_at:
        .asciz  " AT "
txt_ms:
        .asciz  " MS"

; Reasons for a skipped test
txt_nomem:
        .asciz  "TOO LITTLE MEMORY"
txt_addrbad:
        .asciz  "ERROR IN TEST 01"
txt_noops:
        .asciz  "NO OPS"
txt_nozps:
        .asciz  "NO ZPS"
txt_no87s:
        .asciz  "NO 8087"
txt_nov30:
        .asciz  "NO V30"
txt_needplug:
        .asciz  "NEEDS A TEST PLUG"
txt_noasp:
        .asciz  "NO ASP"
txt_nokes:
        .asciz  "NO KES"
txt_nofloppy:
        .asciz  "NO READABLE FLOPPY"
txt_noide:
        .asciz  "NO IDE INTERFACE"
txt_nodevice:
        .asciz  "NO IDE DEVICE"
txt_cancel:
        .asciz  "CANCELLED"

; Remarks
txt_withplug:
        .asciz  "ALSO WITH PLUG"
txt_noplug:
        .asciz  "ONLY PARITY BIT"
txt_retries:
        .asciz  " RETRIES"

; Errors
txt_edata:
        .asciz  "WRONG DATA"
txt_eaddr:
        .asciz  "ADDRESS LINE"
txt_ecell:
        .asciz  "MEMORY"
txt_eper:
        .asciz  "NO ERROR REGISTER OR MORE THAN ONE BELONGS TO THIS CARD"
txt_eperval:
        .asciz  "PARITY REGISTER"
txt_enmi:
        .asciz  "NUMBER OF NMIS"
txt_ezpsclr:
        .asciz  "ERROR BITS OF THE ZPS CANNOT BE CLEARED"
txt_ezps:
        .asciz  "NMIS, ERROR BITS"
txt_ecpu:
        .asciz  "RESULT"
txt_eflags:
        .asciz  "FLAGS"
txt_eregs:
        .asciz  "REGISTERS"
txt_eloop:
        .asciz  "LOOP INSTRUCTIONS"
txt_ejump:
        .asciz  "CONDITIONAL JUMP, OPCODE"
txt_estring:
        .asciz  "STRING INSTRUCTIONS"
txt_emode:
        .asciz  "ADDRESSING MODES"
txt_eflags2:
        .asciz  "AN INTERRUPT DOES NOT RETURN THE FLAGS"
txt_eint:
        .asciz  "INTERRUPT"
txt_e8087:
        .asciz  "RESULT OF THE 8087"
txt_e8087s:
        .asciz  "STATUS OF THE 8087"
txt_epusha:
        .asciz  "PUSHA, POPA"
txt_etest1:
        .asciz  "TEST1"
txt_ecnt0:
        .asciz  "COUNTER 0 OR 1 DOES NOT COUNT OR HAS A WRONG CLOCK"
txt_ecnt1:
        .asciz  "COUNTER 1 (* 8)"
txt_ecnt2:
        .asciz  "COUNTER 2"
txt_epic:
        .asciz  "MASK REGISTER"
txt_emasked:
        .asciz  "INTERRUPTS ALTHOUGH MASKED"
txt_ernoint2:
        .asciz  "NO INTERRUPT 2 (TIMER)"
txt_ernoint3:
        .asciz  "NO INTERRUPT 3 (ASP)"
txt_ernoint4:
        .asciz  "NO INTERRUPT 4 (PRINTER)"
txt_ernoint6:
        .asciz  "NO INTERRUPT 6 (KEYBOARD)"
txt_ernoint7:
        .asciz  "NO INTERRUPT 7 (TERMINAL CARD)"
txt_eintnum:
        .asciz  "NUMBER OF INTERRUPTS"
txt_ebadint:
        .asciz  "UNEXPECTED INTERRUPTS"
txt_erom:
        .asciz  "CHECKSUM (HIGH BYTE: ODD ADDRESSES)"
txt_etimeout:
        .asciz  "TIME IN 1/1.2288 US"
txt_eppib:
        .asciz  "PORT B"
txt_eppic:
        .asciz  "PORT C"
txt_eusart:
        .asciz  "NO CHARACTER FROM THE TEST LOOP, OR A STATUS ERROR"
txt_eusarts:
        .asciz  "USART STATUS"
txt_eprint:
        .asciz  "STATUS LINES"
txt_epit:
        .asciz  "COUNTER 0"
txt_ectc:
        .asciz  "COUNTER BITS THAT CHANGE"
txt_ectcint:
        .asciz  "INTERRUPTS IN 50 MS"
txt_chan:
        .ascii  ", CHANNEL "
txt_chann:
        .asciz  "0"
txt_esio:
        .asciz  "NO CHARACTER"
txt_esiodata:
        .asciz  "STATUS, DATA"
txt_epar:
        .asciz  "DATA, PARITY BIT"
txt_eifsp:
        .asciz  "OUTPUT, INPUT"
txt_eterm:
        .asciz  "NO ANSWER TO ESC [ C"
txt_etermans:
        .asciz  "BEGIN OF THE ANSWER TO ESC [ C"
txt_da:
        .byte   27
        .asciz  "[c"
txt_ekes:
        .asciz  "THE KES DOES NOT ANSWER"
txt_ewub:
        .asciz  "THE KES ACCEPTS A WRONG WAKE-UP BLOCK"
txt_ekesrom:
        .asciz  "KES DIAGNOSIS: ROM"
txt_ekesram:
        .asciz  "KES DIAGNOSIS: RAM"
txt_ekesctc:
        .asciz  "KES DIAGNOSIS: CTC"
txt_ekesdmac:
        .asciz  "KES DIAGNOSIS: DMA"
txt_ekesbuf:
        .asciz  "TRANSFER OF THE KES BUFFER"
txt_ekesz80:
        .asciz  "PROGRAM FOR THE UA 880"
txt_ekesint:
        .asciz  "NUMBER OF KES INTERRUPTS"
txt_ekesdma:
        .asciz  "DATA OF THE KES"
txt_ekescpu:
        .asciz  "THE CPU COPIES WRONG DATA DURING A TRANSFER OF THE KES"
txt_cyl:
        .asciz  "CYLINDER "
txt_head:
        .asciz  " HEAD "
txt_eread:
        .asciz  "READ ERROR"
txt_ewrite:
        .asciz  "WRITE ERROR"
txt_ecompare:
        .asciz  "WRONG DATA"
txt_wdrive:
        .asciz  "    WRITE TO DRIVE F (0 TO 3) "
txt_wsure:
        .ascii  "    THE CONTENTS ARE READ BEFORE AND WRITTEN BACK, BUT AN ERROR CAN DAMAGE THEM"
        .byte   10
        .asciz  "    TYPE YES TO GO ON: "
txt_eslow:
        .asciz  "SLOW CLOCK IN 0.01 MHZ"
txt_efast:
        .asciz  "THE FAST CLOCK IS NOT FASTER"
txt_eswitch:
        .asciz  "BIT 4 OF PORT A"
txt_eident:
        .asciz  "NO IDENTIFICATION: ERROR, STATUS"
txt_eidereg:
        .asciz  "REGISTER"
txt_eidedata:
        .asciz  "SLOW AND FAST CLOCK GIVE DIFFERENT DATA"
txt_esector:
        .asciz  "CANNOT READ A SECTOR: ERROR, STATUS"
txt_device:
        .ascii  ", DEVICE "
txt_dev:
        .asciz  "0"
txt_clear:
        .byte   27
        .ascii  "[2J"
        .byte   27
        .asciz  "[H"
txt_csi:
        .byte   27
        .asciz  "["
txt_normal:
        .byte   27
        .asciz  "[0m"
txt_screen:
        .asciz  "IS ALL OF THIS RIGHT, ALSO THE DIAGONAL OF STARS (Y/N)? "
txt_escreen:
        .asciz  "THE PICTURE IS WRONG"
txt_keys:
        .asciz  "ESC TWICE ENDS"
txt_ekey:
        .asciz  "ERROR BITS OF THE USART"
