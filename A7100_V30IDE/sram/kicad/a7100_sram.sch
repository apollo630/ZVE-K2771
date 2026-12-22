EESchema Schematic File Version 4
EELAYER 30 0
EELAYER END
$Descr A3 16535 11693
encoding utf-8
Sheet 1 1
Title "1 MiB SRAM card for Robotron A7100"
Date "2023-08-24"
Rev "1.1"
Comp ""
Comment1 ""
Comment2 ""
Comment3 ""
Comment4 ""
$EndDescr
$Comp
L power:PWR_FLAG #FLG01
U 1 1 64E96871
P 850 2800
F 0 "#FLG01" H 850 2875 50  0001 C CNN
F 1 "PWR_FLAG" V 850 2928 50  0000 L CNN
F 2 "" H 850 2800 50  0001 C CNN
F 3 "~" H 850 2800 50  0001 C CNN
	1    850  2800
	1    0    0    -1  
$EndComp
Wire Wire Line
	950  3000 850  3000
Wire Wire Line
	950  3500 850  3500
Wire Wire Line
	850  3500 850  3400
Connection ~ 850  3000
Wire Wire Line
	950  3100 850  3100
Connection ~ 850  3100
Wire Wire Line
	850  3100 850  3000
Wire Wire Line
	950  3200 850  3200
Connection ~ 850  3200
Wire Wire Line
	850  3200 850  3100
Wire Wire Line
	950  3300 850  3300
Connection ~ 850  3300
Wire Wire Line
	850  3300 850  3200
Wire Wire Line
	950  3400 850  3400
Connection ~ 850  3400
Wire Wire Line
	850  3400 850  3300
Text Label 850  2950 1    50   ~ 0
VCC
NoConn ~ 950  3600
NoConn ~ 950  3700
NoConn ~ 950  3800
NoConn ~ 950  3900
Wire Wire Line
	850  2800 850  3000
Wire Wire Line
	950  4000 850  4000
Wire Wire Line
	850  4000 850  4100
Wire Wire Line
	950  4100 850  4100
Connection ~ 850  4100
Wire Wire Line
	850  4100 850  4200
Wire Wire Line
	950  4200 850  4200
Connection ~ 850  4200
Wire Wire Line
	850  4200 850  4300
Wire Wire Line
	950  4300 850  4300
Connection ~ 850  4300
Wire Wire Line
	950  4400 850  4400
Wire Wire Line
	850  4300 850  4400
Connection ~ 850  4400
Wire Wire Line
	850  4400 850  4500
Wire Wire Line
	950  4500 850  4500
Connection ~ 850  4500
Wire Wire Line
	850  4500 850  4600
Wire Wire Line
	950  4600 850  4600
Connection ~ 850  4600
Wire Wire Line
	950  4700 850  4700
Connection ~ 850  4700
Wire Wire Line
	850  4700 850  4800
Wire Wire Line
	850  4800 950  4800
Connection ~ 850  4800
Wire Wire Line
	850  4800 850  4900
Wire Wire Line
	950  4900 850  4900
Connection ~ 850  4900
Text Label 850  5100 1    50   ~ 0
GND
Wire Wire Line
	850  4900 850  5100
$Comp
L power:PWR_FLAG #FLG02
U 1 1 64E89645
P 850 5100
F 0 "#FLG02" H 850 5175 50  0001 C CNN
F 1 "PWR_FLAG" V 850 5228 50  0000 L CNN
F 2 "" H 850 5100 50  0001 C CNN
F 3 "~" H 850 5100 50  0001 C CNN
	1    850  5100
	-1   0    0    1   
$EndComp
Wire Wire Line
	2350 3200 2450 3200
Wire Wire Line
	2450 3200 2450 3300
Wire Wire Line
	2450 3300 2350 3300
NoConn ~ 2350 2900
NoConn ~ 2350 3000
NoConn ~ 2350 3100
NoConn ~ 2350 3400
NoConn ~ 2350 1900
NoConn ~ 2350 2000
NoConn ~ 2350 2100
NoConn ~ 2350 2200
NoConn ~ 2350 2300
NoConn ~ 2350 2400
NoConn ~ 2350 2500
NoConn ~ 2350 2600
NoConn ~ 2350 2700
NoConn ~ 2350 6100
NoConn ~ 2350 6200
NoConn ~ 2350 8100
NoConn ~ 2350 8200
NoConn ~ 2350 8300
NoConn ~ 2350 1500
NoConn ~ 2350 1600
Wire Wire Line
	850  4600 850  4700
$Comp
L my_connectors:mms16 X1
U 1 1 64EA15BE
P 1650 4900
F 0 "X1" H 1650 8738 70  0000 C CNN
F 1 "mms16" H 1500 1500 70  0001 C CNN
F 2 "Connector_DIN:DIN41612_C_3x32_Male_Horizontal_THT" V 1600 4800 50  0001 C CNN
F 3 "" H 2000 6800 50  0001 C CNN
	1    1650 4900
	1    0    0    -1  
$EndComp
$Comp
L Logic_Programmable:GAL16V8 U1
U 1 1 64EA5238
P 3650 1800
F 0 "U1" H 3900 1200 50  0000 C CNN
F 1 "GAL16V8" V 3650 1800 50  0000 C CNN
F 2 "Package_DIP:DIP-20_W7.62mm_Socket_LongPads" H 3650 1800 50  0001 C CNN
F 3 "" H 3650 1800 50  0001 C CNN
	1    3650 1800
	1    0    0    -1  
$EndComp
$Comp
L my_parts:BS62LV4006-PIP55 U5
U 1 1 64EABA16
P 7000 5000
F 0 "U5" H 6650 3950 50  0000 C CNN
F 1 "BS62LV4006-PIP55" V 7000 5000 50  0000 C CNN
F 2 "Package_DIP:DIP-32_W15.24mm_Socket_LongPads" H 7000 5100 50  0001 C CNN
F 3 "https://www.alliancememory.com/wp-content/uploads/pdf/AS6C4008.pdf" H 7000 5100 50  0001 C CNN
	1    7000 5000
	-1   0    0    -1  
$EndComp
NoConn ~ 2350 6000
NoConn ~ 2350 5900
NoConn ~ 2350 5800
NoConn ~ 2350 5700
$Comp
L 74xx:74LS04 U8
U 1 1 64EBB258
P 9250 6200
F 0 "U8" H 9200 6200 50  0000 C CNN
F 1 "74LS04" H 9350 6050 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 6200 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 6200 50  0001 C CNN
	1    9250 6200
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U8
U 2 1 64EBB25E
P 9250 6550
F 0 "U8" H 9200 6550 50  0000 C CNN
F 1 "74LS04" H 9350 6400 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 6550 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 6550 50  0001 C CNN
	2    9250 6550
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U8
U 3 1 64EBB264
P 9250 6900
F 0 "U8" H 9200 6900 50  0000 C CNN
F 1 "74LS04" H 9350 6750 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 6900 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 6900 50  0001 C CNN
	3    9250 6900
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U8
U 4 1 64EBB26A
P 9250 7250
F 0 "U8" H 9200 7250 50  0000 C CNN
F 1 "74LS04" H 9350 7100 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 7250 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 7250 50  0001 C CNN
	4    9250 7250
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U8
U 5 1 64EBB270
P 9250 7600
F 0 "U8" H 9200 7600 50  0000 C CNN
F 1 "74LS04" H 9350 7450 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 7600 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 7600 50  0001 C CNN
	5    9250 7600
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U8
U 6 1 64EBB276
P 9250 7950
F 0 "U8" H 9200 7950 50  0000 C CNN
F 1 "74LS04" H 9350 7800 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 7950 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 7950 50  0001 C CNN
	6    9250 7950
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U7
U 1 1 64EC881D
P 9250 4100
F 0 "U7" H 9200 4100 50  0000 C CNN
F 1 "74LS04" H 9350 3950 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 4100 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 4100 50  0001 C CNN
	1    9250 4100
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U7
U 2 1 64EC8823
P 9250 4450
F 0 "U7" H 9200 4450 50  0000 C CNN
F 1 "74LS04" H 9350 4300 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 4450 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 4450 50  0001 C CNN
	2    9250 4450
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U7
U 3 1 64EC8829
P 9250 4800
F 0 "U7" H 9200 4800 50  0000 C CNN
F 1 "74LS04" H 9350 4650 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 4800 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 4800 50  0001 C CNN
	3    9250 4800
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U7
U 4 1 64EC882F
P 9250 5150
F 0 "U7" H 9200 5150 50  0000 C CNN
F 1 "74LS04" H 9350 5000 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 5150 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 5150 50  0001 C CNN
	4    9250 5150
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U7
U 5 1 64EC8835
P 9250 5500
F 0 "U7" H 9200 5500 50  0000 C CNN
F 1 "74LS04" H 9350 5350 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 5500 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 5500 50  0001 C CNN
	5    9250 5500
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U7
U 6 1 64EC883B
P 9250 5850
F 0 "U7" H 9200 5850 50  0000 C CNN
F 1 "74LS04" H 9350 5700 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 5850 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 5850 50  0001 C CNN
	6    9250 5850
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U10
U 1 1 64EF7C55
P 9250 10450
F 0 "U10" H 9200 10450 50  0000 C CNN
F 1 "74LS04" H 9350 10300 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 10450 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 10450 50  0001 C CNN
	1    9250 10450
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U10
U 2 1 64EF7C5B
P 3200 3100
F 0 "U10" H 3150 3100 50  0000 C CNN
F 1 "74LS04" H 3300 2950 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 3200 3100 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 3200 3100 50  0001 C CNN
	2    3200 3100
	1    0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U10
U 3 1 64EF7C61
P 4150 3100
F 0 "U10" H 4100 3100 50  0000 C CNN
F 1 "74LS04" H 4250 2950 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 4150 3100 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 4150 3100 50  0001 C CNN
	3    4150 3100
	1    0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U10
U 4 1 64EF7C67
P 11150 2200
F 0 "U10" H 11100 2200 50  0000 C CNN
F 1 "74LS04" H 11250 2050 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 11150 2200 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 11150 2200 50  0001 C CNN
	4    11150 2200
	1    0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U10
U 5 1 64EF7C6D
P 11150 2550
F 0 "U10" H 11100 2550 50  0000 C CNN
F 1 "74LS04" H 11250 2400 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 11150 2550 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 11150 2550 50  0001 C CNN
	5    11150 2550
	1    0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U10
U 6 1 64EF7C73
P 11150 2900
F 0 "U10" H 11100 2900 50  0000 C CNN
F 1 "74LS04" H 11250 2750 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 11150 2900 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 11150 2900 50  0001 C CNN
	6    11150 2900
	1    0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U9
U 1 1 64EF7C79
P 9250 8350
F 0 "U9" H 9200 8350 50  0000 C CNN
F 1 "74LS04" H 9350 8200 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 8350 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 8350 50  0001 C CNN
	1    9250 8350
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U9
U 2 1 64EF7C7F
P 9250 8700
F 0 "U9" H 9200 8700 50  0000 C CNN
F 1 "74LS04" H 9350 8550 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 8700 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 8700 50  0001 C CNN
	2    9250 8700
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U9
U 3 1 64EF7C85
P 9250 9050
F 0 "U9" H 9200 9050 50  0000 C CNN
F 1 "74LS04" H 9350 8900 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 9050 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 9050 50  0001 C CNN
	3    9250 9050
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U9
U 4 1 64EF7C8B
P 9250 9400
F 0 "U9" H 9200 9400 50  0000 C CNN
F 1 "74LS04" H 9350 9250 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 9400 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 9400 50  0001 C CNN
	4    9250 9400
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U9
U 5 1 64EF7C91
P 9250 9750
F 0 "U9" H 9200 9750 50  0000 C CNN
F 1 "74LS04" H 9350 9600 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 9750 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 9750 50  0001 C CNN
	5    9250 9750
	-1   0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U9
U 6 1 64EF7C97
P 9250 10100
F 0 "U9" H 9200 10100 50  0000 C CNN
F 1 "74LS04" H 9350 9950 50  0000 C CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9250 10100 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9250 10100 50  0001 C CNN
	6    9250 10100
	-1   0    0    -1  
$EndComp
Wire Wire Line
	9550 4100 9800 4100
Text Label 9800 4100 2    50   ~ 0
~ADR1
Wire Wire Line
	9550 4450 9800 4450
Text Label 9800 4450 2    50   ~ 0
~ADR2
Wire Wire Line
	9550 4800 9800 4800
Text Label 9800 4800 2    50   ~ 0
~ADR3
Wire Wire Line
	9550 5150 9800 5150
Text Label 9800 5150 2    50   ~ 0
~ADR4
Wire Wire Line
	9550 5500 9800 5500
Text Label 9800 5500 2    50   ~ 0
~ADR5
Wire Wire Line
	9550 5850 9800 5850
Text Label 9800 5850 2    50   ~ 0
~ADR6
Wire Wire Line
	9550 6200 9800 6200
Text Label 9800 6200 2    50   ~ 0
~ADR7
Wire Wire Line
	9550 6550 9800 6550
Text Label 9800 6550 2    50   ~ 0
~ADR8
Wire Wire Line
	9550 6900 9800 6900
Text Label 9800 6900 2    50   ~ 0
~ADR9
Wire Wire Line
	9550 7250 9800 7250
Text Label 9800 7250 2    50   ~ 0
~ADRA
Wire Wire Line
	9550 7600 9800 7600
Text Label 9800 7600 2    50   ~ 0
~ADRB
Wire Wire Line
	9550 7950 9800 7950
Text Label 9800 7950 2    50   ~ 0
~ADRC
Wire Wire Line
	9550 8350 9800 8350
Text Label 9800 8350 2    50   ~ 0
~ADRD
Wire Wire Line
	9550 8700 9800 8700
Text Label 9800 8700 2    50   ~ 0
~ADRE
Wire Wire Line
	9550 9050 9800 9050
Text Label 9800 9050 2    50   ~ 0
~ADRF
Wire Wire Line
	9550 9400 9800 9400
Text Label 9800 9400 2    50   ~ 0
~ADR10
Wire Wire Line
	9550 9750 9800 9750
Text Label 9800 9750 2    50   ~ 0
~ADR11
Wire Wire Line
	9550 10100 9800 10100
Text Label 9800 10100 2    50   ~ 0
~ADR12
Wire Wire Line
	9550 10450 9800 10450
Text Label 9800 10450 2    50   ~ 0
~ADR13
NoConn ~ 10850 2200
NoConn ~ 10850 2550
NoConn ~ 10850 2900
NoConn ~ 11450 2200
NoConn ~ 11450 2550
NoConn ~ 11450 2900
Text Label 8900 4100 2    50   ~ 0
ADR1
Text Label 8900 4450 2    50   ~ 0
ADR2
Text Label 8900 4800 2    50   ~ 0
ADR3
Text Label 8900 5150 2    50   ~ 0
ADR4
Text Label 8900 5500 2    50   ~ 0
ADR5
Text Label 8900 5850 2    50   ~ 0
ADR6
Text Label 8900 6200 2    50   ~ 0
ADR7
Text Label 8900 6550 2    50   ~ 0
ADR8
Text Label 8900 6900 2    50   ~ 0
ADR9
Text Label 8900 7250 2    50   ~ 0
ADRA
Text Label 8900 7600 2    50   ~ 0
ADRB
Text Label 8900 8350 2    50   ~ 0
ADRD
Text Label 8900 8700 2    50   ~ 0
ADRE
Text Label 8900 9050 2    50   ~ 0
ADRF
Text Label 8950 9400 2    50   ~ 0
ADR10
Text Label 8950 9750 2    50   ~ 0
ADR11
Text Label 8950 10100 2    50   ~ 0
ADR12
Text Label 8950 10450 2    50   ~ 0
ADR13
Text Label 8900 7950 2    50   ~ 0
ADRC
Text Label 7600 4100 0    50   ~ 0
ADR1
Text Label 7600 4200 0    50   ~ 0
ADR2
Text Label 7600 4300 0    50   ~ 0
ADR3
Text Label 7600 4400 0    50   ~ 0
ADR4
Text Label 7600 4500 0    50   ~ 0
ADR5
Text Label 7600 4600 0    50   ~ 0
ADR6
Text Label 7600 4700 0    50   ~ 0
ADR7
Wire Wire Line
	7500 4800 7800 4800
Text Label 7600 4800 0    50   ~ 0
ADR8
Text Label 7600 4900 0    50   ~ 0
ADR9
Text Label 7600 5000 0    50   ~ 0
ADRA
Text Label 7600 5100 0    50   ~ 0
ADRB
Text Label 7600 5200 0    50   ~ 0
ADRC
Text Label 7800 5300 2    50   ~ 0
ADRD
Text Label 7600 5400 0    50   ~ 0
ADRE
Text Label 7600 5500 0    50   ~ 0
ADRF
Text Label 7550 5600 0    50   ~ 0
ADR10
Text Label 7550 5700 0    50   ~ 0
ADR11
Text Label 7550 5800 0    50   ~ 0
ADR12
Text Label 7550 5900 0    50   ~ 0
ADR13
Wire Wire Line
	2650 3800 2350 3800
Text Label 2400 3800 0    50   ~ 0
~ADR1
Wire Wire Line
	2650 3900 2350 3900
Text Label 2400 3900 0    50   ~ 0
~ADR2
Wire Wire Line
	2650 4000 2350 4000
Text Label 2400 4000 0    50   ~ 0
~ADR3
Wire Wire Line
	2650 4100 2350 4100
Text Label 2400 4100 0    50   ~ 0
~ADR4
Wire Wire Line
	2650 4200 2350 4200
Text Label 2400 4200 0    50   ~ 0
~ADR5
Wire Wire Line
	2650 4300 2350 4300
Text Label 2400 4300 0    50   ~ 0
~ADR6
Wire Wire Line
	2650 4400 2350 4400
Text Label 2400 4400 0    50   ~ 0
~ADR7
Wire Wire Line
	2650 4500 2350 4500
Text Label 2400 4500 0    50   ~ 0
~ADR8
Wire Wire Line
	2650 4600 2350 4600
Text Label 2400 4600 0    50   ~ 0
~ADR9
Wire Wire Line
	2650 4700 2350 4700
Text Label 2400 4700 0    50   ~ 0
~ADRA
Wire Wire Line
	2650 4800 2350 4800
Text Label 2400 4800 0    50   ~ 0
~ADRB
Wire Wire Line
	2650 4900 2350 4900
Text Label 2400 4900 0    50   ~ 0
~ADRC
Wire Wire Line
	2650 5000 2350 5000
Text Label 2400 5000 0    50   ~ 0
~ADRD
Wire Wire Line
	2650 5100 2350 5100
Text Label 2400 5100 0    50   ~ 0
~ADRE
Wire Wire Line
	2650 5200 2350 5200
Text Label 2400 5200 0    50   ~ 0
~ADRF
Wire Wire Line
	2650 5300 2350 5300
Text Label 2400 5300 0    50   ~ 0
~ADR10
Wire Wire Line
	2650 5400 2350 5400
Text Label 2400 5400 0    50   ~ 0
~ADR11
Wire Wire Line
	2650 5500 2350 5500
Text Label 2400 5500 0    50   ~ 0
~ADR12
Wire Wire Line
	2650 5600 2350 5600
Text Label 2400 5600 0    50   ~ 0
~ADR13
Wire Wire Line
	3650 1100 3650 1000
Text Label 3650 1100 1    50   ~ 0
VCC
$Comp
L power:VCC #PWR01
U 1 1 6511360B
P 3650 1000
F 0 "#PWR01" H 3650 850 50  0001 C CNN
F 1 "VCC" H 3665 1173 50  0000 C CNN
F 2 "" H 3650 1000 50  0001 C CNN
F 3 "" H 3650 1000 50  0001 C CNN
	1    3650 1000
	1    0    0    -1  
$EndComp
Wire Wire Line
	7000 3900 7000 3750
Text Label 7000 3850 1    50   ~ 0
VCC
$Comp
L power:VCC #PWR09
U 1 1 6513CA12
P 7000 3750
F 0 "#PWR09" H 7000 3600 50  0001 C CNN
F 1 "VCC" H 7015 3923 50  0000 C CNN
F 2 "" H 7000 3750 50  0001 C CNN
F 3 "" H 7000 3750 50  0001 C CNN
	1    7000 3750
	-1   0    0    -1  
$EndComp
$Comp
L power:GND #PWR02
U 1 1 651B8815
P 3650 2650
F 0 "#PWR02" H 3650 2400 50  0001 C CNN
F 1 "GND" H 3655 2477 50  0000 C CNN
F 2 "" H 3650 2650 50  0001 C CNN
F 3 "" H 3650 2650 50  0001 C CNN
	1    3650 2650
	1    0    0    -1  
$EndComp
Text Label 3550 2550 2    50   ~ 0
GND
$Comp
L power:GND #PWR010
U 1 1 651BFF75
P 7000 6250
F 0 "#PWR010" H 7000 6000 50  0001 C CNN
F 1 "GND" H 7005 6077 50  0000 C CNN
F 2 "" H 7000 6250 50  0001 C CNN
F 3 "" H 7000 6250 50  0001 C CNN
	1    7000 6250
	-1   0    0    -1  
$EndComp
Text Label 7000 6300 1    50   ~ 0
GND
Wire Wire Line
	3650 2500 3650 2550
Wire Wire Line
	7000 6100 7000 6250
$Comp
L my_parts:BS62LV4006-PIP55 U6
U 1 1 65252CDD
P 7000 9600
F 0 "U6" H 6650 8550 50  0000 C CNN
F 1 "BS62LV4006-PIP55" V 7000 9600 50  0000 C CNN
F 2 "Package_DIP:DIP-32_W15.24mm_Socket_LongPads" H 7000 9700 50  0001 C CNN
F 3 "https://www.alliancememory.com/wp-content/uploads/pdf/AS6C4008.pdf" H 7000 9700 50  0001 C CNN
	1    7000 9600
	-1   0    0    -1  
$EndComp
Wire Wire Line
	7000 8500 7000 8350
Text Label 7000 8450 1    50   ~ 0
VCC
$Comp
L power:VCC #PWR011
U 1 1 65252D0B
P 7000 8350
F 0 "#PWR011" H 7000 8200 50  0001 C CNN
F 1 "VCC" H 7015 8523 50  0000 C CNN
F 2 "" H 7000 8350 50  0001 C CNN
F 3 "" H 7000 8350 50  0001 C CNN
	1    7000 8350
	-1   0    0    -1  
$EndComp
$Comp
L power:GND #PWR012
U 1 1 65252D11
P 7000 10850
F 0 "#PWR012" H 7000 10600 50  0001 C CNN
F 1 "GND" H 7005 10677 50  0000 C CNN
F 2 "" H 7000 10850 50  0001 C CNN
F 3 "" H 7000 10850 50  0001 C CNN
	1    7000 10850
	-1   0    0    -1  
$EndComp
Text Label 7000 10900 1    50   ~ 0
GND
Wire Wire Line
	7000 10700 7000 10850
Text Label 2900 1300 0    50   ~ 0
~MRDC
Text Label 2900 1400 0    50   ~ 0
~MWTC
NoConn ~ 3150 2100
NoConn ~ 3150 2000
NoConn ~ 3150 1900
NoConn ~ 3150 1800
NoConn ~ 3150 1700
Wire Wire Line
	3150 2200 3150 2550
Wire Wire Line
	3150 2550 3650 2550
Connection ~ 3650 2550
Wire Wire Line
	3650 2550 3650 2650
Wire Wire Line
	2550 3700 2350 3700
Wire Wire Line
	2650 3600 2350 3600
Text Label 3100 1500 2    50   ~ 0
~ADR0
Text Label 3100 1600 2    50   ~ 0
~BHEN
$Comp
L 74xx:74LS245 U3
U 1 1 652CE206
P 4450 6900
F 0 "U3" H 4200 6250 50  0000 C CNN
F 1 "74LS245" H 4450 6600 50  0000 C CNN
F 2 "Package_DIP:DIP-20_W7.62mm_Socket_LongPads" H 4450 6900 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS245" H 4450 6900 50  0001 C CNN
	1    4450 6900
	-1   0    0    -1  
$EndComp
Text Label 4450 6100 1    50   ~ 0
VCC
$Comp
L power:VCC #PWR05
U 1 1 652CE20D
P 4450 6000
F 0 "#PWR05" H 4450 5850 50  0001 C CNN
F 1 "VCC" H 4465 6173 50  0000 C CNN
F 2 "" H 4450 6000 50  0001 C CNN
F 3 "" H 4450 6000 50  0001 C CNN
	1    4450 6000
	-1   0    0    -1  
$EndComp
$Comp
L power:GND #PWR06
U 1 1 652CE213
P 4450 7800
F 0 "#PWR06" H 4450 7550 50  0001 C CNN
F 1 "GND" H 4455 7627 50  0000 C CNN
F 2 "" H 4450 7800 50  0001 C CNN
F 3 "" H 4450 7800 50  0001 C CNN
	1    4450 7800
	-1   0    0    -1  
$EndComp
Wire Wire Line
	4450 7700 4450 7800
Text Label 4450 7850 1    50   ~ 0
GND
Wire Wire Line
	4450 6000 4450 6100
$Comp
L 74xx:74LS245 U2
U 1 1 653174CA
P 4450 4600
F 0 "U2" H 4200 3950 50  0000 C CNN
F 1 "74LS245" H 4450 4300 50  0000 C CNN
F 2 "Package_DIP:DIP-20_W7.62mm_Socket_LongPads" H 4450 4600 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS245" H 4450 4600 50  0001 C CNN
	1    4450 4600
	-1   0    0    -1  
$EndComp
Text Label 4450 3800 1    50   ~ 0
VCC
$Comp
L power:VCC #PWR03
U 1 1 653174D1
P 4450 3700
F 0 "#PWR03" H 4450 3550 50  0001 C CNN
F 1 "VCC" H 4465 3873 50  0000 C CNN
F 2 "" H 4450 3700 50  0001 C CNN
F 3 "" H 4450 3700 50  0001 C CNN
	1    4450 3700
	-1   0    0    -1  
$EndComp
$Comp
L power:GND #PWR04
U 1 1 653174D7
P 4450 5500
F 0 "#PWR04" H 4450 5250 50  0001 C CNN
F 1 "GND" H 4455 5327 50  0000 C CNN
F 2 "" H 4450 5500 50  0001 C CNN
F 3 "" H 4450 5500 50  0001 C CNN
	1    4450 5500
	-1   0    0    -1  
$EndComp
Wire Wire Line
	4450 5400 4450 5500
Text Label 4450 5550 1    50   ~ 0
GND
Wire Wire Line
	4450 3700 4450 3800
Wire Wire Line
	2350 6400 3150 6400
Wire Wire Line
	3950 7100 3850 7100
Wire Wire Line
	3950 4800 3850 4800
Wire Wire Line
	3850 4800 3850 7100
Connection ~ 3850 7100
Wire Wire Line
	3950 7000 3750 7000
Wire Wire Line
	3950 4700 3750 4700
Wire Wire Line
	2350 7100 3850 7100
Wire Wire Line
	3750 4700 3750 7000
Connection ~ 3750 7000
Wire Wire Line
	3750 7000 2350 7000
Wire Wire Line
	3950 6900 3650 6900
Wire Wire Line
	3950 4600 3650 4600
Wire Wire Line
	3650 4600 3650 6900
Connection ~ 3650 6900
Wire Wire Line
	3650 6900 2350 6900
Wire Wire Line
	3950 6800 3550 6800
Wire Wire Line
	3950 4500 3550 4500
Wire Wire Line
	3550 4500 3550 6800
Connection ~ 3550 6800
Wire Wire Line
	3550 6800 2350 6800
Wire Wire Line
	3950 6700 3450 6700
Wire Wire Line
	3950 4400 3450 4400
Wire Wire Line
	3450 4400 3450 6700
Connection ~ 3450 6700
Wire Wire Line
	3450 6700 2350 6700
Wire Wire Line
	3950 6600 3350 6600
Wire Wire Line
	3950 4300 3350 4300
Wire Wire Line
	3350 4300 3350 6600
Connection ~ 3350 6600
Wire Wire Line
	3350 6600 2350 6600
Wire Wire Line
	3950 6500 3250 6500
Wire Wire Line
	3950 4200 3250 4200
Wire Wire Line
	3250 4200 3250 6500
Connection ~ 3250 6500
Wire Wire Line
	3250 6500 2350 6500
Wire Wire Line
	3950 4100 3150 4100
Wire Wire Line
	3150 4100 3150 6400
Connection ~ 3150 6400
Wire Wire Line
	3150 6400 3950 6400
$Comp
L 74xx:74LS245 U4
U 1 1 653DB7E3
P 4450 9200
F 0 "U4" H 4200 8550 50  0000 C CNN
F 1 "74LS245" H 4450 8900 50  0000 C CNN
F 2 "Package_DIP:DIP-20_W7.62mm_Socket_LongPads" H 4450 9200 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS245" H 4450 9200 50  0001 C CNN
	1    4450 9200
	-1   0    0    -1  
$EndComp
Text Label 4450 8400 1    50   ~ 0
VCC
$Comp
L power:VCC #PWR07
U 1 1 653DB7EA
P 4450 8300
F 0 "#PWR07" H 4450 8150 50  0001 C CNN
F 1 "VCC" H 4465 8473 50  0000 C CNN
F 2 "" H 4450 8300 50  0001 C CNN
F 3 "" H 4450 8300 50  0001 C CNN
	1    4450 8300
	-1   0    0    -1  
$EndComp
$Comp
L power:GND #PWR08
U 1 1 653DB7F0
P 4450 10100
F 0 "#PWR08" H 4450 9850 50  0001 C CNN
F 1 "GND" H 4455 9927 50  0000 C CNN
F 2 "" H 4450 10100 50  0001 C CNN
F 3 "" H 4450 10100 50  0001 C CNN
	1    4450 10100
	-1   0    0    -1  
$EndComp
Wire Wire Line
	4450 10000 4450 10100
Text Label 4450 10150 1    50   ~ 0
GND
Wire Wire Line
	4450 8300 4450 8400
Wire Wire Line
	2350 7200 3850 7200
Wire Wire Line
	3850 7200 3850 8700
Wire Wire Line
	3850 8700 3950 8700
Wire Wire Line
	2350 7300 3750 7300
Wire Wire Line
	3750 7300 3750 8800
Wire Wire Line
	2350 7400 3650 7400
Wire Wire Line
	3650 7400 3650 8900
Wire Wire Line
	3650 8900 3950 8900
Wire Wire Line
	2350 7500 3550 7500
Wire Wire Line
	3550 7500 3550 9000
Wire Wire Line
	3550 9000 3950 9000
Wire Wire Line
	2350 7600 3450 7600
Wire Wire Line
	3450 7600 3450 9100
Wire Wire Line
	3450 9100 3950 9100
Wire Wire Line
	2350 7700 3350 7700
Wire Wire Line
	3350 7700 3350 9200
Wire Wire Line
	3350 9200 3950 9200
Wire Wire Line
	2350 7800 3250 7800
Wire Wire Line
	3250 7800 3250 9300
Wire Wire Line
	3250 9300 3950 9300
Wire Wire Line
	2350 7900 3150 7900
Wire Wire Line
	3150 7900 3150 9400
Wire Wire Line
	3150 9400 3950 9400
Text Label 2600 6400 0    50   ~ 0
~DAT0
Text Label 2600 6500 0    50   ~ 0
~DAT1
Text Label 2600 6600 0    50   ~ 0
~DAT2
Text Label 2600 6700 0    50   ~ 0
~DAT3
Text Label 2600 6800 0    50   ~ 0
~DAT4
Text Label 2600 6900 0    50   ~ 0
~DAT5
Text Label 2600 7000 0    50   ~ 0
~DAT6
Text Label 2600 7100 0    50   ~ 0
~DAT7
Text Label 2600 7200 0    50   ~ 0
~DAT8
Text Label 2600 7300 0    50   ~ 0
~DAT9
Text Label 2600 7400 0    50   ~ 0
~DATA
Text Label 2600 7500 0    50   ~ 0
~DATB
Text Label 2600 7600 0    50   ~ 0
~DATC
Text Label 2600 7700 0    50   ~ 0
~DATD
Text Label 2600 7800 0    50   ~ 0
~DATE
Text Label 2600 7900 0    50   ~ 0
~DATF
Wire Wire Line
	3750 8800 3950 8800
Text Notes 4550 10200 0    100  ~ 0
high\nByte
Text Notes 4550 7900 0    100  ~ 0
swap\nByte
Text Notes 4550 5600 0    100  ~ 0
\nlow\nByte
Text Label 4950 4100 0    50   ~ 0
~D0
Text Label 4950 4200 0    50   ~ 0
~D1
Text Label 4950 4300 0    50   ~ 0
~D2
Text Label 4950 4400 0    50   ~ 0
~D3
Text Label 4950 4500 0    50   ~ 0
~D4
Text Label 4950 4600 0    50   ~ 0
~D5
Text Label 4950 4700 0    50   ~ 0
~D6
Text Label 4950 4800 0    50   ~ 0
~D7
Wire Wire Line
	4950 7100 5450 7100
Wire Wire Line
	4950 7000 5550 7000
Wire Wire Line
	4950 6900 5650 6900
Wire Wire Line
	5650 6900 5650 9200
Wire Wire Line
	4950 6800 5750 6800
Wire Wire Line
	5750 6800 5750 9100
Wire Wire Line
	4950 6700 5850 6700
Wire Wire Line
	5850 6700 5850 9000
Wire Wire Line
	4950 6600 5950 6600
Wire Wire Line
	5950 6600 5950 8900
Wire Wire Line
	4950 6500 6050 6500
Wire Wire Line
	6050 6500 6050 8800
Wire Wire Line
	4950 6400 6150 6400
Wire Wire Line
	6150 6400 6150 8700
Text Label 4950 8700 0    50   ~ 0
~D8
Text Label 4950 8800 0    50   ~ 0
~D9
Text Label 4950 8900 0    50   ~ 0
~DA
Text Label 4950 9000 0    50   ~ 0
~DB
Text Label 4950 9100 0    50   ~ 0
~DC
Text Label 4950 9200 0    50   ~ 0
~DD
Text Label 4950 9300 0    50   ~ 0
~DE
Text Label 4950 9400 0    50   ~ 0
~DF
Wire Wire Line
	4950 9100 5750 9100
Wire Wire Line
	4950 9000 5850 9000
Wire Wire Line
	4950 8900 5950 8900
Wire Wire Line
	4950 9200 5650 9200
Wire Wire Line
	5450 7100 5450 9400
Wire Wire Line
	4950 8800 6050 8800
Wire Wire Line
	4950 8700 6150 8700
Wire Wire Line
	5550 7000 5550 9300
Wire Wire Line
	4950 9300 5550 9300
Connection ~ 6050 8800
Connection ~ 5950 8900
Connection ~ 5850 9000
Connection ~ 5750 9100
Connection ~ 5650 9200
Connection ~ 5550 9300
Connection ~ 5450 9400
Wire Wire Line
	5450 9400 4950 9400
Text Notes 6550 6850 0    100  ~ 0
SRAM 512K x 8\nlow Byte
Wire Wire Line
	4950 9600 5350 9600
Wire Wire Line
	5350 7300 4950 7300
Wire Wire Line
	5350 9900 5350 9600
Connection ~ 5350 9600
Text Label 4200 2000 0    50   ~ 0
~RAMWRITE
Text Label 5700 5300 0    50   ~ 0
~RAMWRITE
Wire Wire Line
	4950 9700 5250 9700
Wire Wire Line
	5250 9700 5250 1800
Wire Wire Line
	4150 1800 5250 1800
Text Label 4200 1800 0    50   ~ 0
~BUFHIGH
Text Label 5250 6200 1    50   ~ 0
~BUFHIGH
Wire Wire Line
	4950 7400 5150 7400
Wire Wire Line
	5150 7400 5150 1700
Text Label 4200 1700 0    50   ~ 0
~BUFSWAP
Text Label 5150 5850 3    50   ~ 0
~BUFSWAP
Text Label 4200 1900 0    50   ~ 0
~BUFLOW
Wire Wire Line
	5450 2000 5450 5000
Connection ~ 5450 5000
Wire Wire Line
	5450 5000 5450 5300
Wire Wire Line
	4950 5000 5450 5000
Wire Wire Line
	4150 2000 5450 2000
Wire Wire Line
	4950 5100 5350 5100
Wire Wire Line
	5350 5100 5350 1900
Connection ~ 5350 7300
Wire Wire Line
	5350 7300 5350 9600
Connection ~ 5450 5300
Text Label 5350 6200 1    50   ~ 0
~RAMWRITE
Wire Wire Line
	5350 9900 6500 9900
Wire Wire Line
	6500 9800 6250 9800
Wire Wire Line
	6250 5200 6500 5200
Wire Wire Line
	6250 5200 6250 9800
Wire Wire Line
	6250 5200 6250 3100
Connection ~ 6250 5200
Text Label 6000 3100 0    50   ~ 0
~RAMOE
Wire Wire Line
	6500 9700 6350 9700
Wire Wire Line
	6350 9700 6350 1500
Text Label 4200 1500 0    50   ~ 0
~CSRAMHIGH
Wire Wire Line
	5450 9400 6500 9400
Wire Wire Line
	5550 9300 6500 9300
Wire Wire Line
	5650 9200 6500 9200
Wire Wire Line
	5750 9100 6500 9100
Wire Wire Line
	5850 9000 6500 9000
Wire Wire Line
	5950 8900 6500 8900
Wire Wire Line
	6050 8800 6500 8800
Wire Wire Line
	6150 8700 6500 8700
Connection ~ 6150 8700
Wire Wire Line
	6500 5100 6450 5100
Wire Wire Line
	6450 5100 6450 1600
Text Label 4200 1600 0    50   ~ 0
~CSRAMLOW
Wire Wire Line
	4950 4100 6500 4100
Wire Wire Line
	4950 4200 6500 4200
Wire Wire Line
	4950 4300 6500 4300
Wire Wire Line
	4950 4400 6500 4400
Wire Wire Line
	4950 4500 6500 4500
Wire Wire Line
	4950 4600 6500 4600
Wire Wire Line
	4950 4700 6500 4700
Wire Wire Line
	4950 4800 6500 4800
Text Label 4200 1300 0    50   ~ 0
~XACK
Wire Wire Line
	5350 5300 5450 5300
Wire Wire Line
	5350 5300 5350 7300
Wire Wire Line
	5450 5300 6500 5300
Text Label 5700 9900 0    50   ~ 0
~RAMWRITE
Text Notes 5600 11000 0    100  ~ 0
SRAM 512K x 8\nhigh Byte
Text Notes 3750 2600 0    100  ~ 0
control GAL\n
Entry Wire Line
	2650 5600 2750 5500
Entry Wire Line
	2650 5500 2750 5400
Entry Wire Line
	2650 5400 2750 5300
Entry Wire Line
	2650 5300 2750 5200
Entry Wire Line
	2650 5200 2750 5100
Entry Wire Line
	2650 5100 2750 5000
Entry Wire Line
	2650 5000 2750 4900
Entry Wire Line
	2650 4900 2750 4800
Entry Wire Line
	2650 4800 2750 4700
Entry Wire Line
	2650 4700 2750 4600
Entry Wire Line
	2650 4600 2750 4500
Entry Wire Line
	2650 4500 2750 4400
Entry Wire Line
	2650 4400 2750 4300
Entry Wire Line
	2650 4300 2750 4200
Entry Wire Line
	2650 4200 2750 4100
Entry Wire Line
	2650 4100 2750 4000
Entry Wire Line
	2650 4000 2750 3900
Entry Wire Line
	2650 3900 2750 3800
Entry Wire Line
	2650 3800 2750 3700
Wire Wire Line
	7500 4100 7800 4100
Wire Wire Line
	7500 4200 7800 4200
Wire Wire Line
	7500 4300 7800 4300
Wire Wire Line
	7500 4400 7800 4400
Wire Wire Line
	7500 4500 7800 4500
Wire Wire Line
	7500 4600 7800 4600
Wire Wire Line
	7500 4700 7800 4700
Wire Wire Line
	7500 4900 7800 4900
Wire Wire Line
	7500 5000 7800 5000
Wire Wire Line
	7500 5100 7800 5100
Wire Wire Line
	7500 5200 7800 5200
Wire Wire Line
	7500 5300 7800 5300
Wire Wire Line
	7500 5400 7800 5400
Wire Wire Line
	7500 5500 7800 5500
Wire Wire Line
	7500 5600 7800 5600
Wire Wire Line
	7500 5700 7800 5700
Wire Wire Line
	7500 5800 7800 5800
Wire Wire Line
	7500 5900 7800 5900
Entry Wire Line
	7800 5900 7900 5800
Entry Wire Line
	7800 5800 7900 5700
Entry Wire Line
	7800 5700 7900 5600
Entry Wire Line
	7800 5600 7900 5500
Entry Wire Line
	7800 5500 7900 5400
Entry Wire Line
	7800 5400 7900 5300
Entry Wire Line
	7800 5300 7900 5200
Entry Wire Line
	7800 5200 7900 5100
Entry Wire Line
	7800 5200 7900 5100
Entry Wire Line
	7800 4700 7900 4600
Entry Wire Line
	7800 4600 7900 4500
Entry Wire Line
	7800 4500 7900 4400
Entry Wire Line
	7800 4400 7900 4300
Entry Wire Line
	7800 4300 7900 4200
Entry Wire Line
	7800 4100 7900 4000
Entry Wire Line
	7800 4200 7900 4100
Entry Wire Line
	7800 4800 7900 4700
Entry Wire Line
	7800 4900 7900 4800
Entry Wire Line
	7800 5000 7900 4900
Entry Wire Line
	7800 5100 7900 5000
Text Label 7600 8700 0    50   ~ 0
ADR1
Text Label 7600 8800 0    50   ~ 0
ADR2
Text Label 7600 8900 0    50   ~ 0
ADR3
Text Label 7600 9000 0    50   ~ 0
ADR4
Text Label 7600 9100 0    50   ~ 0
ADR5
Text Label 7600 9200 0    50   ~ 0
ADR6
Text Label 7600 9300 0    50   ~ 0
ADR7
Wire Wire Line
	7500 9400 7800 9400
Text Label 7600 9400 0    50   ~ 0
ADR8
Text Label 7600 9500 0    50   ~ 0
ADR9
Text Label 7600 9600 0    50   ~ 0
ADRA
Text Label 7600 9700 0    50   ~ 0
ADRB
Text Label 7600 9800 0    50   ~ 0
ADRC
Text Label 7800 9900 2    50   ~ 0
ADRD
Text Label 7600 10000 0    50   ~ 0
ADRE
Text Label 7600 10100 0    50   ~ 0
ADRF
Text Label 7550 10200 0    50   ~ 0
ADR10
Text Label 7550 10300 0    50   ~ 0
ADR11
Text Label 7550 10400 0    50   ~ 0
ADR12
Text Label 7550 10500 0    50   ~ 0
ADR13
Wire Wire Line
	7500 8700 7800 8700
Wire Wire Line
	7500 8800 7800 8800
Wire Wire Line
	7500 8900 7800 8900
Wire Wire Line
	7500 9000 7800 9000
Wire Wire Line
	7500 9100 7800 9100
Wire Wire Line
	7500 9200 7800 9200
Wire Wire Line
	7500 9300 7800 9300
Wire Wire Line
	7500 9500 7800 9500
Wire Wire Line
	7500 9600 7800 9600
Wire Wire Line
	7500 9700 7800 9700
Wire Wire Line
	7500 9800 7800 9800
Wire Wire Line
	7500 9900 7800 9900
Wire Wire Line
	7500 10000 7800 10000
Wire Wire Line
	7500 10100 7800 10100
Wire Wire Line
	7500 10200 7800 10200
Wire Wire Line
	7500 10300 7800 10300
Wire Wire Line
	7500 10400 7800 10400
Wire Wire Line
	7500 10500 7800 10500
Entry Wire Line
	7800 10500 7900 10400
Entry Wire Line
	7800 10400 7900 10300
Entry Wire Line
	7800 10300 7900 10200
Entry Wire Line
	7800 10200 7900 10100
Entry Wire Line
	7800 10100 7900 10000
Entry Wire Line
	7800 10000 7900 9900
Entry Wire Line
	7800 9900 7900 9800
Entry Wire Line
	7800 9800 7900 9700
Entry Wire Line
	7800 9800 7900 9700
Entry Wire Line
	7800 9300 7900 9200
Entry Wire Line
	7800 9200 7900 9100
Entry Wire Line
	7800 9100 7900 9000
Entry Wire Line
	7800 9000 7900 8900
Entry Wire Line
	7800 8900 7900 8800
Entry Wire Line
	7800 8700 7900 8600
Entry Wire Line
	7800 8800 7900 8700
Entry Wire Line
	7800 9400 7900 9300
Entry Wire Line
	7800 9500 7900 9400
Entry Wire Line
	7800 9600 7900 9500
Entry Wire Line
	7800 9700 7900 9600
Wire Wire Line
	8950 4100 8650 4100
Entry Wire Line
	8550 4000 8650 4100
Entry Wire Line
	8550 4350 8650 4450
Entry Wire Line
	8550 4700 8650 4800
Entry Wire Line
	8550 5050 8650 5150
Entry Wire Line
	8550 5400 8650 5500
Entry Wire Line
	8550 5750 8650 5850
Entry Wire Line
	8550 6100 8650 6200
Entry Wire Line
	8550 6450 8650 6550
Entry Wire Line
	8550 6800 8650 6900
Entry Wire Line
	8550 7150 8650 7250
Entry Wire Line
	8550 7500 8650 7600
Entry Wire Line
	8550 7850 8650 7950
Entry Wire Line
	8550 8250 8650 8350
Entry Wire Line
	8550 8600 8650 8700
Entry Wire Line
	8550 8950 8650 9050
Entry Wire Line
	8550 9300 8650 9400
Entry Wire Line
	8550 9650 8650 9750
Entry Wire Line
	8550 10000 8650 10100
Entry Wire Line
	8550 10350 8650 10450
Wire Wire Line
	8650 4450 8950 4450
Wire Wire Line
	8650 4800 8950 4800
Wire Wire Line
	8650 5150 8950 5150
Wire Wire Line
	8650 5500 8950 5500
Wire Wire Line
	8650 5850 8950 5850
Wire Wire Line
	8650 6200 8950 6200
Wire Wire Line
	8650 6550 8950 6550
Wire Wire Line
	8650 6900 8950 6900
Wire Wire Line
	8650 7250 8950 7250
Wire Wire Line
	8650 7600 8950 7600
Wire Wire Line
	8650 7950 8950 7950
Wire Wire Line
	8650 8350 8950 8350
Wire Wire Line
	8650 8700 8950 8700
Wire Wire Line
	8650 9050 8950 9050
Wire Wire Line
	8650 9400 8950 9400
Wire Wire Line
	8650 9750 8950 9750
Wire Wire Line
	8650 10100 8950 10100
Wire Wire Line
	8950 10450 8650 10450
Wire Bus Line
	8550 3850 7900 3850
Entry Wire Line
	9800 10450 9900 10350
Entry Wire Line
	9800 10100 9900 10000
Entry Wire Line
	9800 9750 9900 9650
Entry Wire Line
	9800 9400 9900 9300
Entry Wire Line
	9800 9050 9900 8950
Entry Wire Line
	9800 8700 9900 8600
Entry Wire Line
	9800 8350 9900 8250
Entry Wire Line
	9800 7950 9900 7850
Entry Wire Line
	9800 7600 9900 7500
Entry Wire Line
	9800 7250 9900 7150
Entry Wire Line
	9800 6900 9900 6800
Entry Wire Line
	9800 6550 9900 6450
Entry Wire Line
	9800 6200 9900 6100
Entry Wire Line
	9800 5850 9900 5750
Entry Wire Line
	9800 5500 9900 5400
Entry Wire Line
	9800 5150 9900 5050
Entry Wire Line
	9800 4800 9900 4700
Entry Wire Line
	9800 4450 9900 4350
Entry Wire Line
	9800 4100 9900 4000
Wire Bus Line
	2750 3400 9900 3400
Text Notes 7550 3300 0    100  ~ 0
system address bus
Text Notes 8300 5750 1    100  ~ 0
buffered address bus
Text Notes 8550 10850 0    100  ~ 0
address bus drivers
Wire Wire Line
	5150 1700 4150 1700
Wire Wire Line
	5350 1900 4150 1900
Wire Wire Line
	6350 1500 4150 1500
Wire Wire Line
	6450 1600 4150 1600
Wire Wire Line
	2350 1300 2750 1300
Wire Wire Line
	2350 1400 3150 1400
Wire Wire Line
	2350 1700 2450 1700
Wire Wire Line
	2450 1700 2450 750 
Wire Wire Line
	2450 750  4450 750 
Wire Wire Line
	2550 1500 2550 3700
Wire Wire Line
	2550 1500 3150 1500
Wire Wire Line
	2650 1600 2650 3600
Wire Wire Line
	2650 1600 3150 1600
Text Notes 650  8600 0    100  ~ 0
MMS16\nX1 system bus connector
$Comp
L 74xx:74LS04 U10
U 7 1 665655C5
P 9400 2100
F 0 "U10" H 9630 2146 50  0000 L CNN
F 1 "74LS04" H 9630 2055 50  0000 L CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 9400 2100 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 9400 2100 50  0001 C CNN
	7    9400 2100
	1    0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U7
U 7 1 6656679B
P 7150 2100
F 0 "U7" H 7380 2146 50  0000 L CNN
F 1 "74LS04" H 7380 2055 50  0000 L CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 7150 2100 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 7150 2100 50  0001 C CNN
	7    7150 2100
	1    0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U8
U 7 1 665684FB
P 7900 2100
F 0 "U8" H 8130 2146 50  0000 L CNN
F 1 "74LS04" H 8130 2055 50  0000 L CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 7900 2100 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 7900 2100 50  0001 C CNN
	7    7900 2100
	1    0    0    -1  
$EndComp
$Comp
L 74xx:74LS04 U9
U 7 1 66569493
P 8650 2100
F 0 "U9" H 8880 2146 50  0000 L CNN
F 1 "74LS04" H 8880 2055 50  0000 L CNN
F 2 "Package_DIP:DIP-14_W7.62mm_Socket_LongPads" H 8650 2100 50  0001 C CNN
F 3 "http://www.ti.com/lit/gpn/sn74LS04" H 8650 2100 50  0001 C CNN
	7    8650 2100
	1    0    0    -1  
$EndComp
$Comp
L Device:C C1
U 1 1 666642E9
P 5350 900
F 0 "C1" H 5465 946 50  0000 L CNN
F 1 "100n" H 5465 855 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 5388 750 50  0001 C CNN
F 3 "~" H 5350 900 50  0001 C CNN
	1    5350 900 
	1    0    0    -1  
$EndComp
$Comp
L Device:C C2
U 1 1 66664CDF
P 5800 900
F 0 "C2" H 5915 946 50  0000 L CNN
F 1 "100n" H 5915 855 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 5838 750 50  0001 C CNN
F 3 "~" H 5800 900 50  0001 C CNN
	1    5800 900 
	1    0    0    -1  
$EndComp
$Comp
L Device:C C3
U 1 1 66666D91
P 6250 900
F 0 "C3" H 6365 946 50  0000 L CNN
F 1 "100n" H 6365 855 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 6288 750 50  0001 C CNN
F 3 "~" H 6250 900 50  0001 C CNN
	1    6250 900 
	1    0    0    -1  
$EndComp
$Comp
L Device:C C4
U 1 1 66666D97
P 6700 900
F 0 "C4" H 6815 946 50  0000 L CNN
F 1 "100n" H 6815 855 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 6738 750 50  0001 C CNN
F 3 "~" H 6700 900 50  0001 C CNN
	1    6700 900 
	1    0    0    -1  
$EndComp
$Comp
L Device:C C5
U 1 1 66680B1A
P 7150 900
F 0 "C5" H 7265 946 50  0000 L CNN
F 1 "100n" H 7265 855 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 7188 750 50  0001 C CNN
F 3 "~" H 7150 900 50  0001 C CNN
	1    7150 900 
	1    0    0    -1  
$EndComp
$Comp
L Device:C C6
U 1 1 66680B20
P 7600 900
F 0 "C6" H 7715 946 50  0000 L CNN
F 1 "100n" H 7715 855 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 7638 750 50  0001 C CNN
F 3 "~" H 7600 900 50  0001 C CNN
	1    7600 900 
	1    0    0    -1  
$EndComp
$Comp
L Device:C C7
U 1 1 66680B26
P 8050 900
F 0 "C7" H 8165 946 50  0000 L CNN
F 1 "100n" H 8165 855 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 8088 750 50  0001 C CNN
F 3 "~" H 8050 900 50  0001 C CNN
	1    8050 900 
	1    0    0    -1  
$EndComp
$Comp
L Device:C C8
U 1 1 66680B2C
P 8500 900
F 0 "C8" H 8615 946 50  0000 L CNN
F 1 "100n" H 8615 855 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 8538 750 50  0001 C CNN
F 3 "~" H 8500 900 50  0001 C CNN
	1    8500 900 
	1    0    0    -1  
$EndComp
$Comp
L Device:C C9
U 1 1 666998B5
P 8950 900
F 0 "C9" H 9065 946 50  0000 L CNN
F 1 "100n" H 9065 855 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 8988 750 50  0001 C CNN
F 3 "~" H 8950 900 50  0001 C CNN
	1    8950 900 
	1    0    0    -1  
$EndComp
$Comp
L Device:C C10
U 1 1 666998BB
P 9400 900
F 0 "C10" H 9515 946 50  0000 L CNN
F 1 "100n" H 9515 855 50  0000 L CNN
F 2 "Capacitor_THT:C_Disc_D5.0mm_W2.5mm_P5.00mm" H 9438 750 50  0001 C CNN
F 3 "~" H 9400 900 50  0001 C CNN
	1    9400 900 
	1    0    0    -1  
$EndComp
$Comp
L Device:CP C11
U 1 1 666B4205
P 9850 900
F 0 "C11" H 9968 946 50  0000 L CNN
F 1 "47uF, 16V" H 9968 855 50  0000 L CNN
F 2 "Capacitor_THT:CP_Radial_D5.0mm_P2.50mm" H 9888 750 50  0001 C CNN
F 3 "~" H 9850 900 50  0001 C CNN
	1    9850 900 
	1    0    0    -1  
$EndComp
Wire Wire Line
	5350 1050 5800 1050
Connection ~ 7150 1050
Connection ~ 5800 1050
Wire Wire Line
	5800 1050 6250 1050
Connection ~ 6250 1050
Wire Wire Line
	6250 1050 6700 1050
Connection ~ 6700 1050
Wire Wire Line
	6700 1050 7150 1050
Connection ~ 8650 2600
Wire Wire Line
	7150 1050 7600 1050
Connection ~ 7600 1050
Wire Wire Line
	7600 1050 8050 1050
Connection ~ 8050 1050
Wire Wire Line
	8050 1050 8500 1050
Connection ~ 8500 1050
Wire Wire Line
	8500 1050 8950 1050
Connection ~ 8950 1050
Wire Wire Line
	8950 1050 9400 1050
Connection ~ 9400 1050
Wire Wire Line
	5350 750  5800 750 
Connection ~ 5800 750 
Wire Wire Line
	5800 750  6250 750 
Connection ~ 6250 750 
Wire Wire Line
	6250 750  6700 750 
Connection ~ 6700 750 
Wire Wire Line
	6700 750  7150 750 
Connection ~ 7150 750 
Wire Wire Line
	7150 750  7600 750 
Connection ~ 7600 750 
Wire Wire Line
	7600 750  8050 750 
Connection ~ 8050 750 
Wire Wire Line
	8050 750  8500 750 
Connection ~ 8500 750 
Wire Wire Line
	8500 750  8950 750 
Connection ~ 8950 750 
Wire Wire Line
	8950 750  9400 750 
Connection ~ 7900 2600
Wire Wire Line
	7900 2600 8650 2600
Wire Wire Line
	7150 2600 7900 2600
Wire Wire Line
	7150 1600 7900 1600
Connection ~ 7900 1600
Wire Wire Line
	7900 1600 8650 1600
Connection ~ 8650 1600
Connection ~ 9400 1600
Connection ~ 9400 2600
Text Label 11150 750  0    50   ~ 0
VCC
Text Label 9900 1600 0    50   ~ 0
VCC
Text Label 11150 1050 0    50   ~ 0
GND
Text Label 9900 2600 0    50   ~ 0
GND
$Comp
L power:GND #PWR0101
U 1 1 66849906
P 10050 2600
F 0 "#PWR0101" H 10050 2350 50  0001 C CNN
F 1 "GND" H 10055 2427 50  0000 C CNN
F 2 "" H 10050 2600 50  0001 C CNN
F 3 "" H 10050 2600 50  0001 C CNN
	1    10050 2600
	0    -1   -1   0   
$EndComp
$Comp
L power:GND #PWR0102
U 1 1 6684A577
P 11300 1050
F 0 "#PWR0102" H 11300 800 50  0001 C CNN
F 1 "GND" H 11305 877 50  0000 C CNN
F 2 "" H 11300 1050 50  0001 C CNN
F 3 "" H 11300 1050 50  0001 C CNN
	1    11300 1050
	0    -1   -1   0   
$EndComp
$Comp
L power:VCC #PWR0103
U 1 1 6684AD14
P 10050 1600
F 0 "#PWR0103" H 10050 1450 50  0001 C CNN
F 1 "VCC" H 10065 1773 50  0000 C CNN
F 2 "" H 10050 1600 50  0001 C CNN
F 3 "" H 10050 1600 50  0001 C CNN
	1    10050 1600
	0    1    1    0   
$EndComp
$Comp
L power:VCC #PWR0104
U 1 1 6684B876
P 11300 750
F 0 "#PWR0104" H 11300 600 50  0001 C CNN
F 1 "VCC" H 11315 923 50  0000 C CNN
F 2 "" H 11300 750 50  0001 C CNN
F 3 "" H 11300 750 50  0001 C CNN
	1    11300 750 
	0    1    1    0   
$EndComp
Wire Wire Line
	9400 1600 10050 1600
Wire Wire Line
	9400 2600 10050 2600
Wire Wire Line
	9400 1050 9850 1050
Wire Wire Line
	8650 1600 9400 1600
Wire Wire Line
	8650 2600 9400 2600
Wire Wire Line
	9400 750  9850 750 
Connection ~ 9400 750 
Text Notes 7550 2800 0    100  ~ 0
address driver power
Text Notes 7550 1250 0    100  ~ 0
decoupling
Text Notes 10900 3300 0    100  ~ 0
unused
Text Notes 10600 9350 0    79   ~ 0
General notes:\n\nThis SRAM card is meant to be a simple replacement for 3..4 OPS K3571 DRAM \ncards for the Robotron A7100. It yields a total of 992 KiB of usable memory.\nThe card is designed for MUTOS1700. It does not work with (unpatched) \nversions of SCP1700 and CP/K.\n\nThe card does not have the parity features of OPS K3571. Also, there is\nno address decoding at all! The card simply occupies the complete 20 Bit \naddress space of the 8086/V30. Address bits 20..23 from the system bus are\nnot decoded either since they are not used in the A7100. There is also no \ndecode required to exclude the 32 KiB system ROM at 0xf8000..0xfffff, \nsince it is decoded inside the ZVE already and belongs to the local \naddress space.\n\nThe SRAM card requires a patch to the system ROM in order to pass ACT. This\nis due to its memory size (>896 KiB) and the missing parity capabilities.\n\nGAL specific notes:\n\n/XACK is activated right away as soon as memory read or write strobes are\ngetting active.
$Comp
L Connector_Generic:Conn_01x18 J1
U 1 1 66932E3B
P 11500 4700
F 0 "J1" H 11580 4692 50  0000 L CNN
F 1 "Conn_01x18" H 11580 4601 50  0000 L CNN
F 2 "Connector_PinHeader_2.54mm:PinHeader_1x18_P2.54mm_Horizontal" H 11500 4700 50  0001 C CNN
F 3 "~" H 11500 4700 50  0001 C CNN
	1    11500 4700
	1    0    0    -1  
$EndComp
Wire Wire Line
	10800 3900 11300 3900
Wire Wire Line
	11300 4000 10800 4000
Wire Wire Line
	11300 4100 10800 4100
Wire Wire Line
	11300 4200 10800 4200
Wire Wire Line
	11300 4300 10800 4300
Wire Wire Line
	11300 4400 10800 4400
Wire Wire Line
	11300 4500 10800 4500
Wire Wire Line
	11300 4600 10800 4600
Wire Wire Line
	11300 4700 10800 4700
Wire Wire Line
	11300 4800 10800 4800
Text Label 10850 4800 0    50   ~ 0
GND
Text Label 10850 5600 0    50   ~ 0
~MRDC
Text Label 10850 5500 0    50   ~ 0
~MWTC
Text Label 10850 5400 0    50   ~ 0
~ADR0
Text Label 10850 5300 0    50   ~ 0
~BHEN
Text Label 10850 5200 0    50   ~ 0
~XACK
Text Label 10850 5100 0    50   ~ 0
~BUFLOW
Text Label 10850 5000 0    50   ~ 0
~BUFHIGH
Text Label 10850 4900 0    50   ~ 0
~BUFSWAP
Wire Wire Line
	11300 4900 10800 4900
Wire Wire Line
	11300 5000 10800 5000
Wire Wire Line
	11300 5200 10800 5200
Wire Wire Line
	11300 5300 10800 5300
Wire Wire Line
	11300 5400 10800 5400
Wire Wire Line
	11300 5500 10800 5500
Wire Wire Line
	11300 5600 10800 5600
Text Label 10850 3900 0    50   ~ 0
GND
Text Label 10850 4700 0    50   ~ 0
~RAMWRITE
Wire Wire Line
	11300 5100 10800 5100
Text Label 10850 4600 0    50   ~ 0
~RAMOE
Text Label 10850 4500 0    50   ~ 0
~CSRAMLOW
Text Label 10850 4400 0    50   ~ 0
~CSRAMHIGH
Text Label 10850 4300 0    50   ~ 0
~DAT2
Text Label 10850 4200 0    50   ~ 0
~DATA
Text Label 10850 4100 0    50   ~ 0
~D2
Text Label 10850 4000 0    50   ~ 0
~DA
Text Notes 10550 5950 0    100  ~ 0
debug connector
$Comp
L Device:CP C12
U 1 1 66BCCF77
P 10500 900
F 0 "C12" H 10618 946 50  0000 L CNN
F 1 "47uF, 16V" H 10618 855 50  0000 L CNN
F 2 "Capacitor_THT:CP_Radial_D5.0mm_P2.50mm" H 10538 750 50  0001 C CNN
F 3 "~" H 10500 900 50  0001 C CNN
	1    10500 900 
	1    0    0    -1  
$EndComp
Wire Wire Line
	9850 750  10500 750 
Connection ~ 9850 750 
Connection ~ 10500 750 
Wire Wire Line
	10500 750  11300 750 
Wire Wire Line
	9850 1050 10500 1050
Connection ~ 9850 1050
Connection ~ 10500 1050
Wire Wire Line
	10500 1050 11300 1050
NoConn ~ 4150 1400
Wire Wire Line
	4150 1300 4450 1300
Wire Wire Line
	4450 1300 4450 750 
Text Notes 4200 1400 0    50   ~ 0
ACT\n
Wire Wire Line
	4450 3100 6250 3100
Wire Wire Line
	2750 1300 2750 3100
Connection ~ 2750 1300
Wire Wire Line
	2750 1300 3150 1300
Wire Wire Line
	3500 3100 3850 3100
Text Label 3550 3100 0    50   ~ 0
MRDC
Wire Wire Line
	2750 3100 2900 3100
Wire Notes Line
	10500 9500 15600 9500
Wire Notes Line
	15600 9500 15600 6500
Wire Notes Line
	10500 9500 10500 6500
Wire Notes Line
	10500 6500 15600 6500
Wire Bus Line
	8550 3850 8550 10350
Wire Bus Line
	2750 3400 2750 5500
Wire Bus Line
	9900 3400 9900 10350
Wire Bus Line
	7900 3850 7900 10400
$EndSCHEMATC
