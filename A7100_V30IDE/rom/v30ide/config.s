;==============================================================================
; config.s - values that may be changed for a new version
;
; A7100_V30IDE ROM (ZVE K2771.10 with NEC V30 or Intel 8086, with or without the V30IDE board)
; The title with version and date is in title.s.
;==============================================================================

;------------------------------------------------------------------------------
; Time limits and waits in milliseconds. All of them are measured with timer 1, so they do not depend on the CPU clock.
;------------------------------------------------------------------------------
T_CARDS = 2000                  ; after RESET: the keyboard and the cards start
T_TONE = 600                    ; long tone, BREAK is possible from here on
T_BREAK = 3000                  ; time for BREAK after the tone
T_SCREEN = 20000                ; the terminal card has to finish its self test (KGS: about 9 s after RESET)
T_ANSWER = 200                  ; test dialogue with the terminal card: next step of the card
T_CHAR = 3000                   ; the terminal card has to take a character
T_USART = 20                    ; the USART has to send a character (1.2 ms)
T_KEYB = 100                    ; answer of the keyboard, next character
T_KEYB_FIRST = 1000             ; the keyboard sends without a request (K7637.9x)
T_KEYB_RESET = 2000             ; self test of the keyboard K7672
T_KEY = 3000                    ; PIC test: time for a key of the operator
T_KES_RESET = 1000              ; the KES has to answer after its reset (measured: 1.1 ms)
T_KES_BUSY = 100                ; the KES has to be free after a command (measured: 17 us)
T_KES_COMMAND = 15000           ; longest command of the KES (floppy with bad sectors)
T_KES_TEST = 5000               ; one part of the self test of the KES
T_IDE_RESET = 10000             ; an IDE device has to be ready after a reset (measured: 1.5 ms)
T_IDE_COMMAND = 10000           ; longest command of an IDE device
T_IDE_BOOT = 5                  ; seconds before the automatic start from IDE

;------------------------------------------------------------------------------
; Tests with the timers. The PIT works outside its data sheet at 15 MHz, so a single access could fail
;------------------------------------------------------------------------------
TIMER_REPEAT = 99               ; repetitions of a measurement or test with the timers after an error
TIMER_REPEAT_SLOW = 9           ; the same with the slow clock
CLOCK_SETTLE = 0                ; wait after the switch to 15 MHz: 65536 turns of LOOP, about 0.1 s
CLOCK_PAUSE = 0x2000            ; the same between two measurements: about 12 ms at 15 MHz

;------------------------------------------------------------------------------
; Allowed CPU clocks, MHz * 100
;------------------------------------------------------------------------------
SLOW_MIN = 330                  ; 3.6864 MHz with the V30IDE board, 4.9152 MHz with the original clock generator
SLOW_MAX = 540
ORIGINAL_MIN = 430              ; the original clock generator, 4.9152 MHz, is between this value and SLOW_MAX. A ZVE with
                                ; another clock has the V30IDE board
FAST_MIN = 750                  ; 15 MHz, but any other fast clock is good, too: the ROM measures it and works with every value
FAST_MAX = 50000                ; 500 MHz: near the limit of the measurement (clock.s), for a future CPU replacement
